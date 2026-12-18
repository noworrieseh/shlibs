# lib/proc: the script's own processes

`proc` starts processes, waits for them, stops them (or their whole trees), and lets one process wait for
another without a delay. It is to processes what `io` is to bytes: one place for the rules that used to
sit in comments in net.tcp.helper, the watchdogs, the test harness and run.sh.

## Layers

`proc` is the logic. It uses the shell's builtins (`&`, `wait`, `kill`, `read`, `<>`) and asks `ext.proc`
only what needs a tool:

| `proc` | from `ext` |
|---|---|
| `start`, `wait` | nothing (builtins); `io.fd.closefrom` |
| `alive`, `gone` | `ext.proc.state` (procfs: no process; ps elsewhere) |
| `stop` | `ext.proc.children -r` (with -t), `ext.proc.watchdog -s KILL` (the grace), `fs.file.tmpdir`, `ext.fs.remove` |
| `watchdog.*`, `limit` | `ext.proc.watchdog` (exec'd sh), `io.fd.closefrom`, `fs.file.tmpdir`, `ext.fs.remove` |
| `until`, `gone` | `time.sleep` (between checks); `gone`: `ext.proc.state` |
| `latch.*` | `ext.fs.mkfifo` (once per path), `io.fd.open rw`, `io.fd.close` |
| `popen` | `ext.fs.mkfifo`, `ext.fs.remove`, `fs.file.tmpdir`, `io.fd.open`, `io.fd.closefrom`, `proc.latch.*` |
| `sem.*` | `ext.fs.mkfifo`, `ext.fs.mkdir` (new), `ext.fs.move`, `ext.fs.remove` (records), `proc.gone`, `proc.latch.release` |

Imports go from `proc` down to `ext`, `io` and `fs`; nothing in `ext` imports `proc`. The exec'ing `dash`
helpers in ext (`ext.tool.sh.supervise`, `watchdog`) cannot call `proc`, being separate programs; where they
take part in a protocol defined here (the supervisor's `PREFIX.ack` is a latch), they follow it by hand and
say so.

## The contract

1. Everything `proc.start` starts reads /dev/null and holds no descriptor of the script's above 2.
2. Every background thing has a way to wait for its outcome (`proc.wait`, a latch); callers never sleep
   for it.
3. A process writes its own id before it does what makes anyone look for it (ext/DESIGN.md: the
   supervisor's `.child`, the watchdog's `.sleep`).
4. No blocking FIFO open is paired with an own child that may exit before it returns: the child's exit
   (SIGCHLD) lets bash 5 restart the open, which then waits for good (io/fd/DESIGN.md, "FIFOs"). Hold the
   peer with a latch, or open rw.
5. Alive means running: a zombie is not. Processes are known by id, never by command line.
6. Stop is TERM first; KILL only after a grace, or for exec'ing helpers whose TERM can be lost.
7. The only poll is `proc.until` (with `proc.gone`, a proc.until on ext.proc.state), for what no process announces,
   and what ext tools force; its bound only limits how long a failure takes to show.
8. One process waits for another on a FIFO it holds open: a release is never lost, a wait never guesses.
   A release is one newline; one `read` takes one.

## Functions

| function | what | processes |
|---|---|---|
| `proc.start HANDLEVAR CMD [ARG...]` | CMD in the background, stdin /dev/null, descriptors above 2 closed; HANDLEVAR gets its handle | the fork (an external CMD is exec'd in it) |
| `proc.wait HANDLE [STATUSVAR]` | wait for it; its status (128+N for signal N, ksh93's 256+N mapped) | none |
| `proc.wait -t SECONDS HANDLE [STATUSVAR]` | the same for at most SECONDS: 1 when the time ran out (the process left running) | the timer (a sh and its sleep), its stop; two files (the traps saved) |
| `proc.alive HANDLE` | running: `kill -0`, then not a zombie | `ext.proc.state` |
| `proc.stop [-t] [-k SECONDS] HANDLE...` | TERM; KILL after SECONDS (2) to what has not ended; -t the trees; waits | the watchdog (a sh and its sleep's sh), one rm; -t one ps |
| `proc.gone HANDLE [SECONDS]` | ended (gone or a zombie), checking again for up to SECONDS | one `ext.proc.state` per check, sleeps between |
| `proc.until [-t SECONDS] CMD [ARG...]` | run CMD until it succeeds (default 10 s; status 1 when the time ran out): what no process announces | CMD per check, sleeps between |
| `proc.latch.hold PATH FDVAR` | (waiter) make the FIFO if needed, open it rw | mkfifo the first time |
| `proc.latch.release PATH` | (other side) one newline, rw: never waits | none |
| `proc.latch.wait FD` | (waiter) read one line | none |
| `proc.latch.drop FD [PATH]` | close it (and remove the FIFO) | rm with PATH |
| `proc.sem.new PATH N FDVAR` | (owner) a semaphore of N tokens (1-512): the FIFO held rw with N newlines, and PATH.holders | mkfifo, mkdir |
| `proc.sem.wait PATH [PID]` | take a token, waiting for one; give back dead holders' tokens first; with PID, record it | none (proc.gone for a holder kill -0 does not find) |
| `proc.sem.post PATH [PID]` | give a token back (PID's record removed first) | rm with PID |
| `proc.sem.run PATH CMD [ARG...]` | take, run CMD as a child, record CMD as the holder, wait, post; CMD's status | the fork, one rm |
| `proc.sem.reclaim PATH` | give back the tokens of recorded holders that have ended | mv and rm per token given back |
| `proc.sem.drop FD [PATH]` | (owner) close it (and remove the FIFO and the records) | rm with PATH |
| `proc.watchdog.start PID SECONDS FLAGFILE VAR` | after SECONDS create FLAGFILE and TERM PID; VAR gets "WATCHPID FLAGFILE.sleep" | the watchdog (an exec'd sh, its sleep's sh) |
| `proc.watchdog.stop HANDLE` | end it early (KILL), its sleep too (by the id the sleep wrote), and wait for it | none; rm |
| `proc.watchdog.wait HANDLE` | wait until it is done: 0 it fired, 1 it did not, 2 not this shell's child | none |
| `proc.limit SECONDS CMD [ARG...]` | CMD under a watchdog, waited for: its status, or 124 when its time ran out | the fork, the watchdog, one rm |
| `proc.popen FDVAR HANDLEVAR CMD [ARG...]` | CMD in the background, its stdout on a FIFO whose read end FDVAR gets (removed once both ends are open); HANDLEVAR for `proc.wait` | mkfifo, the fork, one rm |

Statuses: 0 done; 1 the answer is no (not alive, still running, nobody holds the latch); 2 a bad
argument, or a process this shell cannot wait for; 3 (`stop -t`) no tool could list the tree.

The handle is a string the caller keeps: today the process id. Functions read its first word, so a handle
may carry more later without changing callers. There is no table of processes and no global state.

## Decisions

- **External commands are exec'd.** `proc.start` runs CMD in a background subshell; an external command is
  exec'd there, so the handle is the command's own id and `kill` reaches it. A function or builtin runs in
  the subshell (the handle is the subshell's): a program it starts as a child is left running when only the
  subshell is stopped, so stop with -t or end the function by exec'ing. ksh93's builtin `sleep` runs in the
  subshell like a function (give `/bin/sleep` to get the program). The test is `command -v` naming a path,
  in the child (one `$(...)`, which costs the child, not the caller); `start.zsh` reads zsh's `functions` and
  `builtins` tables instead.
- **Public dotted names.** An alias is not expanded in a name held in a variable, so `proc.start h
  data.map.get ...` calls `__data_map_get`, as data.array.map does. `alias` is a special builtin and ksh93
  ends the script when given a name it cannot hold (`/bin/sleep`), so only a dotted name of name characters
  is asked about.
- **zsh exit hooks.** A zsh subshell that calls `exit` runs the script's zshexit hooks (fs.file.cleanup's
  would remove the script's temporary directory); one that just ends does not (measured 2026-12-09). The
  child drops them first (`start.zsh`). No other shell passes an EXIT trap to a `( ) &` subshell (measured).
- **wait, then kill -0.** A child that has ended is reaped by `wait`, so `kill -0` fails for it afterwards.
  `kill -0` still succeeding means the wait did not end the process: either it is not this shell's child
  (`wait` said 127 at once: status 2) or a trapped signal cut the wait short, which ends it with 128+N in
  bash, zsh and dash and with 1 in ksh93 (measured), so the status alone cannot tell. Then it waits again.
- **A status of 127 is ambiguous** for a process that is not this shell's child and has already ended:
  `wait` gives 127, as for a child whose command was not found. Documented, not guessed at.
- **Zombies.** Every shell reaps its own children as soon as they end (bash, zsh, dash, ksh93 measured
  2026-12-09: `kill -0` failed for a child that had ended while the shell ran builtins), so for a child a
  zombie is a short moment. The processes of others stay zombies as long as their parent does not wait
  (a supervisor's COMMAND, a grandchild): `alive` and `gone` ask `ext.proc.state` for Z. macOS `ps -o
  stat=` shows Z for a zombie (checked 2026-12-09 with a perl parent that never waits).
- **stop waits; a watchdog gives the grace.** TERM goes to every process (the tree first listed, with -t);
  then a watchdog (`ext.proc.watchdog -s KILL GRACE FILE PID...`, a background sh with its own sleep) is
  started and this shell `wait`s for each of its children, which returns the moment each ends. When all
  have ended, the watchdog is KILLed and its sleep ended by the id the sleep wrote (ext/DESIGN.md), so a
  process that ends on TERM costs no time beyond its own. A process that ignores or loses the TERM is KILLed
  by the watchdog at the end of the grace, which ends the wait. Processes that are not this shell's
  children (descendants, a handle from another subshell) are polled with `proc.gone` for the grace and one
  second more. The watchdog's files are `stop.PID` in `fs.file.tmpdir shlibs-proc`, PID the first process
  signalled: unique among live processes, and a zombie's id is not reused before its wait.
- **stop prints nothing.** bash 3.2 reports a job ended by a signal ("Terminated: 15") on the shell's
  stderr when the next job starts, here the watchdog, even when the job is then waited for with
  `2>/dev/null`; so `proc.stop` runs its body with stderr on /dev/null.
- **proc.until (and so gone) polls 10, 20, 40, 80, 160, 160 ... ms.** A process that ends at once is seen at once, one that
  takes long costs few checks. The sleeps are `time.sleep`: no process in bash 4.1+, zsh and ksh93 (`read -t` on a
  FIFO, the builtin sleep), one `sleep` elsewhere, perl or python3 where that program takes no fraction (lib/time,
  lib/ext). `proc.gone HANDLE S` is
  `proc.until -t S __proc_ended HANDLE` since 2026-12-09; `proc.until` runs any command (a function for a negation or a
  `20 20 12 61 79 80 81 98 704 706 703 705 702 33 100 204 250...)`), in this shell, so a condition can set variables (net.tls.ext's test reads back a server's port this way).

## Latches

A latch lets one process wait for another without a delay and without losing a wake-up. The waiter holds
a FIFO open for reading and writing (`<>`) from before the other side can act; the other side writes one
newline, also through `<>`. Both opens never wait. The system gives the rest:

- a FIFO keeps what is written to it while any descriptor is open on it, so a release before the wait is
  kept, and the wait returns at once;
- a write of at most PIPE_BUF bytes (512 on macOS, 4096 on Linux) is atomic, so releases from several
  processes never mix;
- `read` takes exactly one line from a FIFO and leaves the rest, in all five shells (they read a pipe a
  byte at a time; measured 2026-12-09), so each wait takes one release;
- a trapped signal ends a blocked read (the trap ran within 0.1 s in every shell), so a waiter can be
  stopped; a wait has no time limit of its own.  Except in one instant in dash and bash 3.2: a signal that
  comes after the shell last checked for signals and before it blocks in read() waits for the read to
  return (2026-12-09: once in 300 tries in each; never in bash 5, zsh, ksh93).  Neither shell offers a
  way round it (dash has no `read -t`), so a sender that must end a wait for certain releases the latch
  too, or signals again; the tests send a second TERM after 5 s and note it (`_term_ends`).

**The rule:** hold before the other side can release, that is before starting or telling it. A release
with no holder is lost (a FIFO keeps nothing while no descriptor is open on it); after `drop` with PATH the
FIFO is gone and `release` says so (status 1). `release` checks that PATH is a FIFO first, since `<>` on a
missing path would create a plain file; if the holder removes it between the check and the open, the plain
file is removed again and the status is 1.

A releaser that may die before it releases (the caller of a supervisor) is replaced by a watcher that
releases for it: `ext.tool.sh.supervise` holds `PREFIX.ack` before it starts COMMAND, and its watcher
writes the line when the script is gone; `net.tcp.helper.open` releases it with `proc.latch.release` once
both its FIFO opens have returned.

Not built yet (old/PROC.md, 5.6): broadcast by closing the only write end, and waiting for several events
through one FIFO.

## Semaphores

A counting semaphore is a FIFO with N tokens (newlines) in it, held open rw by its owner (`proc.sem.new`) for as
long as it is used: a FIFO keeps its contents only while a descriptor is open on it. A wait takes one token (one
`read`), blocking in the kernel when there is none; a post writes one back. Any process can wait or post: each
opens the FIFO rw, which never waits. A mutex is a semaphore of one. N is at most 512 (PIPE_BUF on macOS), so the
N tokens go in one atomic write.

**A holder that dies.** A token is an anonymous byte, so a process that takes one and dies without posting it
back would leave the others waiting for good. Two rules together (settled 2026-12-09):

- **Scoped:** `proc.sem.run PATH CMD...` takes a token, starts CMD as a child, records CMD's id as the holder,
  waits for CMD and posts the token back. If the shell running it is stopped, CMD keeps the token as long as it
  runs; its record makes the token come back once CMD has ended. No trap is set: a library cannot put the
  caller's traps back in every shell, and the record makes one unnecessary.
- **Records and reclaim:** a holder is recorded as an empty file PATH.holders/PID.K (K counts one PID's
  tokens). `proc.sem.wait PATH PID` writes one, `proc.sem.post PATH PID` removes one before it posts (so a post
  cut short loses that token rather than lets a reclaim post it a second time), and every wait, post and
  `proc.sem.reclaim` first gives back the tokens of recorded holders that have ended. A holder `kill -0` finds
  costs nothing; one it does not find (gone, or another user's) is asked about with `proc.gone` (a zombie has
  ended). A record is claimed by renaming it to RECORD.claimed (mv: one rename of a file succeeds, the others
  find no source), then the token is posted and the claimed file removed, so concurrent reclaims give a token
  back once. A first version claimed with `mkdir RECORD.claim` and removed record and claim after the post: a
  reclaimer that had seen the record before the removal could claim it again (measured: four reclaims at once
  gave back 4 or 5 tokens for 3 records).

What is still lost: a token taken without a PID and not given back; a token taken by `proc.sem.run` whose shell
is stopped between the take and the record (no command runs there); a token whose reclaimer dies between the
rename and the post. And a holder that ends while every other process is blocked in its wait is noticed only by
the next wait, post or reclaim: no process notices a death it is not the parent of without polling, and the
waiters are blocked in the kernel. An owner that wants it noticed calls `proc.sem.reclaim` (from its own loop,
or when a child it started ends).

**proc.sem.run and stdin.** CMD runs in the background with this shell's stdin and descriptors, as a foreground
command would. A background command's stdin is /dev/null before its own redirections (POSIX, without job
control), so `<&0` would give it /dev/null in dash and ksh93: stdin is copied to the first descriptor of 3 to 9
that is not open, the job reads it, and the copy is closed again. A `{ CMD <&9 9<&- & } 9<&0` group did that in
one line, but ksh93 gave such a job's status as 0 or 127 and zsh lost it ("not a child of this shell", about 1 in
1000 in a subshell; both measured 2026-12-09). zsh keeps stdin for a background command that redirects it, so
`run.zsh` uses `<&0`. `run.ksh` places the stdin redirection inside the subshell: ksh93 93u+m can otherwise keep the
subshell as the job when its final external command is exec'd, which records the wrong PID as the semaphore holder.

**Background functions in bash 3.2.** bash 3.2 execs a `command X` inside a function or `{ }` group run with
`&`: the job ends with that program, and nothing after it in the function runs (measured 2026-12-09: `f() {
command true; echo after; }; f &` prints nothing; `$(f)`, `f | cat` and `( f ) &` are fine). The ext tools run
their programs with `command`, so a shlibs function started as `f &` in bash 3.2 can end early and give the
program's status. `proc.start` and `proc.sem.run` start functions in a `( )` subshell; scripts should do the
same (or use `proc.start`). This is how the first concurrent-reclaim test lost tokens in bash 3.2 only: each
reclaimer, run as `proc.sem.reclaim PATH &`, ended with its `mv`.

## proc.popen

`proc.popen FDVAR HANDLEVAR CMD [ARG...]` gives a command's output as a descriptor, which sh has no other
way to get (no process substitution): CMD runs in the background with its stdout on a FIFO, and this shell
opens the read end. The FIFO lives in `fs.file.tmpdir shlibs-proc` (named popen.K, the first K that
mkfifo takes) and is removed once both ends are open, so nothing is left behind; the caller closes the
descriptor with `io.fd.close` and gets CMD's status with `proc.wait` (HANDLEVAR is required: the job is the
caller's to wait for).

The hazard it is built around: a writer that exits at once can end (SIGCHLD) while the reader's open is
still returning; bash 5 restarts that open, which then waits for a writer that is gone (lib/io/fd/DESIGN.md,
"FIFOs"; this is why the test framework had a `t_fifo_writer`, now gone). So the background side holds a latch,
`popen.K.go`, which it opens before its stdout and reads after CMD is done, and this shell releases it once
its open has returned. The order is the latch rule: this shell holds `popen.K.go` (rw) before it starts the
subshell.

- CMD runs in the subshell (an external command as its child), not exec'd, since the subshell has to read
  the latch afterwards; the handle is the subshell's, its status CMD's. `proc.stop -t` stops CMD with it.
- CMD has /dev/null as stdin and none of this shell's descriptors above 2; the latch's descriptor (3 in the
  subshell) is closed for CMD (`3<&-`): dash's `io.fd.open` hands out 3 first, so without that a CMD saw a
  descriptor 3 (found by the "no descriptor above 2" test).
- Only the read direction is built (PROC.md 9.3). A `w` variant would be the same with the roles swapped.

## proc.wait -t: a time limit that kills nothing

`proc.wait -t SECONDS HANDLE [STATUSVAR]` waits as `proc.wait` does, for at most SECONDS, and says 1 when the time ran
out, leaving the process running (the caller waits again, or stops it). Every other time limit in proc kills the process
it limits (`proc.limit`, the watchdogs), which makes `wait` return; this one must not.

The shell has no `select` and no `wait` with a time limit, and only the parent can see its child end, so the parent must
be in `wait` and the time limit must interrupt it. The one thing that interrupts a `wait` is a signal the shell traps.
(The event FIFO of old/PROC.md 5.6, several notifiers writing named lines to one FIFO, does not fit: no process but the
parent can write "it ended".) So:

- a timer, `( ext.proc.watchdog -s USR2 -r 0.1 -p SECONDS FILE ) &`, sends SIGUSR2 to the shell that started it after
  SECONDS. `-p` is its parent, which is the waiting (sub)shell: `$$` would be the top shell's, and dash and bash 3.2
  cannot tell a subshell its own id.
- `trap '__proc_wait_to=1' USR2` for the length of the wait; `wait` returns early, `kill -0` still finds the process, and
  the flag says the time ran out. Another trapped signal of the script's ends the `wait` too, without the flag: it is
  waited for again, as in `proc.wait`.
- **The repeat (`-r 0.1`).** A signal that comes after the loop has looked at the flag and before `wait` has started runs
  the trap but does not end the `wait` (the same check-then-block gap as dash's and bash 3.2's `read`, "Latches"), so
  the timer sends it again every 0.1 s until it is stopped. A missed signal costs 0.1 s, not a wait for good.
- **The script's traps.** They are saved with `trap >FILE` (dash cannot list them in `$(...)`; all five shells read the
  file back with `.`, a trap of several commands included) and put back after the timer is stopped: with no trap, a
  SIGUSR2 still on its way would end the shell. A shell started with SIGUSR2 ignored cannot trap it; that is checked, and
  is status 2.
- **Stop.** The timer is KILLed and waited for, its first sleep killed by the id it wrote (as `proc.watchdog.stop`
  does); a repeat's 0.1 s sleep is not recorded and ends by itself (recording each one left a stale id file behind,
  written by a sleep forked just before the stop).
- `-t 0` only looks: 1 for a running process, its status for one that has ended (a zombie: `ext.proc.state`).

Measured 2026-12-09 (macOS): a 0.5 s limit returns after about 0.54 s in every shell; the whole call for a process that
ends at once is about the cost of starting and stopping the timer.

## proc.wait in bash: never in `wait` with a signal trapped (wait.bash)

bash 4.4 to 5.3 can lose a child's exit status in the `wait` builtin (2026-12-13, CI run #29: `got [-1]`). When a signal
the script traps comes as the child ends, `waitpid()` in `wait` collects the child and bash leaves the builtin for the
trap before recording the status (`CHECK_WAIT_INTR` in `waitchld`, and `trap_handler`'s longjmp; the same code in 5.1,
5.2 and 5.3). The process is gone and every later `wait` for it gives -1. A child that signals its parent and ends at
once (`kill -USR1 $PPID; exit 4`) loses its status in about 1 of 10 runs in bash 5.1 on Linux; macOS's scheduling
rarely lines the two up. No shell code can get the status back, so bash must not be in `wait` when it can happen.

Outside `wait`, bash's SIGCHLD handler collects a child the moment it ends and keeps its status, which `wait` then gives
at once. So proc.wait in bash (wait.bash, which replaces `__proc_wait` and `__proc_wait_t`):

- a process that has ended: `wait` reads the kept status (asked until two answers agree, since a trapped signal during
  it gives 128+N);
- its own child (in `jobs -p`), running, no signal trapped (`trap -p`): a blocking `wait`, which nothing can cut short;
- its own child, running, a signal trapped, and every `-t`: `kill -0` until bash has collected it, 10 ms apart doubling
  to 160 ms, then `wait` reads the kept status. The nap is a process (`ext.proc.sleep`): bash collects a zombie left by
  an interrupted `wait` as it waits for a foreground child, and runs the trap after the nap. `time.sleep`'s `read -t`
  hung here: bash runs a trap inside it, and a trap that sleeps the same way (`proc.gone`) takes the outer read's time
  limit away. A trapped signal waits up to 160 ms for its trap;
- running and not among its jobs: not its child, status 2.

`-t` in bash has no timer, no USR2 trap and no saved traps. bash 3.2's `wait` runs a trap without leaving (SIGINT
aside) and does not lose statuses this way; it uses the same file.

The other shells, measured on Linux (ubuntu2204, a child that signals the script and ends at once, 2026-12-13):

| shell | default proc.wait | with the variant |
|---|---|---|
| dash | none lost in 400 | (keeps the default) |
| zsh | none lost in 400 | (keeps the default) |
| ksh93 (93u+m) | 25 in 200 wrong (`wait` gives 1, then 127) | none in 400 (wait.ksh) |
| bash, POSIX mode | 8 in 200 wrong (-1) | none in 400 (wait.dash) |

- **wait.ksh** is `shlibs.base bash` with one change: ksh93 gives a kept status to one `wait` only (the next says 127),
  so the status is asked for once, and its 256+N mapped to 128+N.
- **wait.dash**: bash in POSIX mode is SHLIBS_SHELL_INT `dash`, so it reads wait.dash, which hands dash back to the default
  (`shell.isbash || return 1`) and gives bash the bash variant. In POSIX mode bash also forgets a status after one
  `wait`, so it asks once, as ksh93 does. The reading of `trap -p` covers its form (no SIG prefix, and every
  signal listed, untrapped ones as `trap -- - NAME`).
- **proc.stop** waits for its own children with `proc.wait`, not `wait`, so a later `proc.wait` finds their status.

Not fixed here, found on the way: in ksh93 93u+m (Linux) a background subshell does not always exec its last command,
so a handle from `proc.start` can be a ksh subshell with the command as its child (`$PPID` in the command is the handle),
and the default `-t`'s watchdog sent SIGUSR2 to a process outside the script; the macOS ksh93 (93u+ 2012) does neither.

## Watchdogs and proc.limit

Moved from net.tcp on 2026-12-09 (PROC.md step 5; every caller renamed, the old names removed):
`net.tcp.watchdog.start`, `.stop`, `.wait` are `proc.watchdog.start`, `.stop`, `.wait`, unchanged; the private
`__net_tcp_limited MS CMD...` is `proc.limit SECONDS CMD...` (seconds, like the rest of proc; net.tcp.capture and
net.tcp.exchange pass the time left with `__net_tcp_ms_to_secs`, which gives 0.000 once the deadline has passed, and
`proc.limit 0` returns 124 without running CMD). net.tls.handshakewatch's handle works with them. lib/net/tcp/DESIGN.md
keeps the history (why the watchdog execs sh, why stop uses SIGKILL, why the sleep writes its own id).

- A watchdog is a background job of the shell that started it, so `proc.watchdog.wait` waits for it with `wait`; for one
  started elsewhere it says 2. Like `proc.wait`, it waits again when a trapped signal cut the wait short (`kill -0` still
  finds it).
- ksh93 can block in `wait PID` for a live process created in a subshell, despite that PID not being this shell's job.
  `proc.watchdog.wait.ksh` checks `jobs -p PID` before waiting and returns 2 for a live non-child. It retries a wait
  interrupted by a signal only while the PID remains a live job. `proc.watchdog.stop.ksh` likewise waits only for a PID
  listed as this shell's job, so stopping a non-child does not block until its timer ends. An ended watchdog can still be
  queried for its kept status.
- `proc.limit` runs CMD as `( __proc_start_run CMD... ) &`, as `proc.start` does, where `__net_tcp_limited` ran
  `"$@" &`: an external command is exec'd in the subshell (so the handle is the program the watchdog kills), a function
  runs there and must end by exec'ing its program, and in bash 3.2 a function run as `f &` would have been cut short by
  its first `command X` ("Background functions in bash 3.2", above). CMD keeps this shell's descriptors (capture's reader
  reads one) and has /dev/null as stdin. The wait is `proc.wait`, which maps ksh93's 256+N and keeps bash 3.2 from
  reporting the killed job.
- SECONDS reach the watchdog as `__proc_secs` makes them (S.mmm); the watchdog's sh has only the `sleep` program, so
  lib/ext rounds up to whole seconds where it takes no fraction (`ext.tool.sleep.operand`), and a limit runs long, never
  short. Until 2026-12-09 `__proc_secs` rounded here, and net.tcp.sleepsecs for net.tls.

## Tests

test/unit/proc. No test sleeps for another process: a process that must be ready first (its trap set, its
child started) says so on a latch the test holds (`_ready_hold` / `_ready_wait` in
test/unit/proc/_helpers.sh), or writes its child's id to a FIFO the test holds rw. What no shell can
wait for is polled with `proc.until` (a zombie forming, a parent's exec: `_state_is`, `_comm_is` in _helpers.sh; a
file another process writes) or `proc.gone`, which is itself tested on a grandchild. The test framework has no
helpers of its own for this any more (`t_wait_for`, `t_fifo_writer` and `t_fifo_done` were removed 2026-12-09): the
tests use proc, as library code does. A test of a trapped signal against a blocked read is bounded by a watchdog, so a
read the trap could not end shows as a KILL (status 137), not as a hung run. Every function has a
`test_perf`; budgets are about four times what was measured (2026-12-09, macOS, load about 1.5):

| call | bash | bash3 | zsh | dash | ksh93 |
|---|---|---|---|---|---|
| `proc.start h true; proc.wait "$h" s` | 4.6 ms | 2.6 ms | 4.7 ms | 2.2 ms | 2.6 ms |
| `proc.wait` (already waited for) | 104 us | 79 us | 143 us | 72 us | 1.2 ms |
| `proc.alive` (ps) | 5.8 ms | 5.1 ms | 4.1 ms | 3.5 ms | 7.1 ms |
| `proc.gone` (one check, ps) | 5.2 ms | 4.8 ms | 5.4 ms | 3.7 ms | 3.3 ms |
| `proc.start h sleep 30; proc.stop "$h"` | 7.8 ms | 6.0 ms | 14.8 ms | 3.6 ms | 6.2 ms |
| `proc.latch.hold` + `drop` (FIFO there) | 181 us | 414 us | 151 us | 2.2 ms | 173 us |
| `proc.latch.release` | 96 us | 107 us | 90 us | 58 us | 58 us |
| `release` + `wait` | 127 us | 84 us | 143 us | 85 us | 110 us |

ksh93's `wait` for a pid it has already reaped takes about 1.2 ms; dash and bash 3.2 open a descriptor
with the portable `io.fd.open`, which looks for a free one first.

Semaphores (2026-12-09, same host):

| call | bash | bash3 | zsh | dash | ksh93 |
|---|---|---|---|---|---|
| `proc.sem.new` + `drop` (mkfifo, mkdir, rm) | 12 ms | 12 ms | 12 ms | 13 ms | 11 ms |
| `proc.sem.wait` + `post` (no records) | 402 us | 553 us | 355 us | 3.3 ms | 336 us |
| `proc.sem.post` | 132 us | 163 us | 134 us | 98 us | 125 us |
| `proc.sem.reclaim` (one running holder) | 90 us | 90 us | 109 us | 67 us | 1.2 ms |
| `proc.sem.run PATH true` | 7.2 ms | 6.6 ms | 6.2 ms | 9.3 ms | 6.0 ms |
