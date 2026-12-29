#!/usr/bin/env bash
set -u
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
drill_begin task-16

own=$(k get crd crystals.final.example.com -o 'jsonpath={.metadata.annotations.final\.example\.com/owner}' 2>/dev/null)
drill_expect_eq "the Final CRD is installed" "ckad-final" "$own"
drill_expect_eq "the CRD serves kind Crystal" "Crystal" \
  "$(k get crd crystals.final.example.com -o 'jsonpath={.spec.names.kind}' 2>/dev/null)"
drill_expect_match "the CRD schema requires gem and carats" "carats gem" \
  "$(k get crd crystals.final.example.com -o 'jsonpath={.spec.versions[0].schema.openAPIV3Schema.properties.spec.required[*]}' 2>/dev/null | tr ' ' '\n' | sort | tr '\n' ' ' | sed 's/ $//')"
drill_expect_exists "the main Crystal instance exists" "crystal/pearl-main"
drill_expect_jp "main crystal gem" "crystal/pearl-main" "{.spec.gem}" "opal"
drill_expect_jp "main crystal carats" "crystal/pearl-main" "{.spec.carats}" "7"
drill_expect_jp "main crystal cut" "crystal/pearl-main" "{.spec.cut}" "oval"
drill_expect_jp "main crystal origin" "crystal/pearl-main" "{.spec.origin}" "lake-topaz"
drill_expect_jp "seed crystal carats updated to 3" "crystal/pearl-seed-crystal" "{.spec.carats}" "3"
drill_expect_jp "seed crystal gem unchanged" "crystal/pearl-seed-crystal" "{.spec.gem}" "beryl"
drill_expect_jp "seed crystal cut unchanged" "crystal/pearl-seed-crystal" "{.spec.cut}" "round"
drill_expect_jp "seed crystal origin unchanged" "crystal/pearl-seed-crystal" "{.spec.origin}" "river-quartz"
_t16_bad=""
_t16_snap=$(k get namespace "$NS" -o 'jsonpath={.metadata.annotations.final\.example\.com/crds-before}' 2>/dev/null) || _t16_snap=
if [ -z "$_t16_snap" ]; then
  _t16_bad="baseline-missing"
elif [ "$_t16_snap" = "-" ]; then
  _t16_bad=""
else
  _t16_rest="$_t16_snap;"
  while [ -n "$_t16_rest" ]; do
    _entry=${_t16_rest%%;*}; _t16_rest=${_t16_rest#*;}
    [ -n "$_entry" ] || continue
    _n=${_entry%%=*}; _ug=${_entry#*=}
    _cur=$(k get crd "$_n" -o 'jsonpath={.metadata.uid}:{.metadata.generation}' 2>/dev/null) || _cur="missing"
    [ "$_cur" = "$_ug" ] || _t16_bad="$_t16_bad $_n"
  done
fi
drill_expect_eq "every pre-existing CRD is unchanged" "" "${_t16_bad# }"
drill_expect_file "saved extracted carat count" "$WORK/carats.txt" "7"

drill_report
