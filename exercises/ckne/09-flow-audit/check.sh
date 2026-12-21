# shellcheck shell=bash
eq "the blocked pod was identified" green kubectl -n ckne-09 get cm answer -o jsonpath='{.data.pod}'
finish
