# Read by Git Bash before each tutorial command on Windows (BASH_ENV, see env.rb).
#
# ros2.exe is a setuptools launcher that passes its command line through the
# ANSI code page: on an English Windows (code page 1252) "Cześć" arrives as
# "Czesc". Calling the ros2 command line through Python keeps the arguments
# in Unicode.
ros2() {
  python -c 'import sys; from ros2cli.cli import main; sys.argv[0] = "ros2"; sys.exit(main())' "$@"
}
