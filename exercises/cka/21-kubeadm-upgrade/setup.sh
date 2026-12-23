# shellcheck shell=bash
kadm_down >/dev/null
kadm_nodes "$(kadm_prev_minor)"
kadm_init
kadm_join
