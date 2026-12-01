#!/bin/sh
# usage: run.sh script.py [args]   (headless GL via xvfb for the previews)
exec xvfb-run -a -s "-screen 0 1280x1024x24" /home/user/tools/bpyenv3.13/bin/python "$@"
