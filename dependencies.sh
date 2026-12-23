#!/bin/bash

#Project dependencies file
#Final authority on what's required to fully build the project

# byond version
export BYOND_MAJOR=516
export BYOND_MINOR=1689

#rust_g git tag (7.1.0 includes the `hash` feature by default; 3.3.0 did NOT,
# which removed hash_file/hash_string and broke asset md5ing / TGUI)
export RUST_G_VERSION=7.1.0

#node version
export NODE_VERSION_LTS=20.13.0
# compatiblility mode MUST work with windows 7
export NODE_VERSION_COMPAT=20.2.0

# SpacemanDMM git tag
export SPACEMAN_DMM_VERSION=suite-1.12

# Python version for mapmerge and other tools
export PYTHON_VERSION=3.10.11
