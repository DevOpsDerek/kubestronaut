# shellcheck shell=bash
eq "the user" sam@example.com kubectl -n cks-16 get cm answer -o jsonpath='{.data.user}'
eq "the address" 172.16.4.20 kubectl -n cks-16 get cm answer -o jsonpath='{.data.ip}'
finish
