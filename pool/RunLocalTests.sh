#!/usr/bin/env bash
# Current stock0 source/VM/WBC focused opaque pool checks, no hosted fallback.
set -euo pipefail
umask 077
cd "$(dirname "$0")/..";compiler="${WANG_GATE_COMPILER:-wang}";scratch=$(mktemp -d /tmp/wang-mysql-pool-tests.XXXXXX);trap 'rm -rf -- "$scratch"' EXIT HUP INT TERM
cp src/lib.wang "$scratch/Mysql.wang";sed 's/^import mysql;/import "Mysql.wang" as mysql;/' pool/src/Lib.wang > "$scratch/Pool.wang"
sed -e 's/^import mysql;/import "Mysql.wang" as mysql;/' -e 's@"../src/Lib.wang"@"Pool.wang"@' pool/tests/Pool.test.wang > "$scratch/Pool.test.wang"
cat "$scratch/Pool.wang" pool/tests/InternalGeneration.append.txt > "$scratch/Internal.test.wang"
CWANG=0 "$compiler" check "$scratch/Pool.test.wang" --ownership
for f in Pool Internal;do CWANG=0 "$compiler" test "$scratch/$f.test.wang" --strict -j 1;CWANG=0 "$compiler" test "$scratch/$f.test.wang" --strict --wbc -j 1;done
for mode in fields forge engine;do
 case "$mode" in fields)printf '%s\n' 'import "Pool.wang" as p; fn bad(lease:p.Lease)->string{return lease.identity;} fn main(){}' > "$scratch/Bad.wang";;forge)printf '%s\n' 'import "Pool.wang" as p;fn main(){const x=new p.Lease{Ok:true,Error:"",identity:"x",index:0,generation:1};Io.Println(x.Ok);}' > "$scratch/Bad.wang";;engine)printf '%s\n' 'import "Pool.wang" as p; fn bad(value:p.Pool)->p.TrustedPoolEngine{return value as p.TrustedPoolEngine;} fn main(){}' > "$scratch/Bad.wang";;esac
 if CWANG=0 "$compiler" check "$scratch/Bad.wang" --ownership > "$scratch/negative.txt" 2>&1;then echo "unexpected opaque success $mode" >&2;exit 1;fi
 grep -Eiq 'private|cannot cast' "$scratch/negative.txt";echo "checked external opaque denial $mode"
done
