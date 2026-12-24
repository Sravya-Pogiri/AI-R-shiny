"""Loads the generator's real package-parsing functions from app_new.py without running its UI."""
import os, re, io, shutil, subprocess, tempfile, zipfile, tarfile
APP = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "app_new.py")
_src = open(APP).read()
_ns = {"re": re, "io": io, "zipfile": zipfile, "tarfile": tarfile, "os": os, "shutil": shutil, "subprocess": subprocess, "tempfile": tempfile, "__file__": APP}
exec(_src[_src.index("def _extract_braced_block"):_src.index("# Parse an R script for function declarations")], _ns)
parse_tar_package = _ns["parse_tar_package"]
