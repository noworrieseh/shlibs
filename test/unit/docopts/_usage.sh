# (not a test) usage text shared by the docopts tests
USAGE_NAVAL='Usage:
  prog ship new <name>...
  prog ship <name> move <x> <y> [--speed=<kn>]
  prog mine (set|remove) <x> <y> [--moored|--drifting]
  prog -h | --help

Options:
  -h --help     Show this screen.
  --speed=<kn>  Speed in knots [default: 10].
  --moored      Moored (anchored) mine.
  --drifting    Drifting mine.
'

# dv KEY: DV = DOCOPT[KEY], read with array.get so it works where DOCOPT is not a native array
dv() { array.get DOCOPT "$1" DV; }
