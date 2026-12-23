# clickhouse-java client-v2: --java 17 --shards 4; 0 = unit, 1 = verify against ClickHouse, 2 = helper test on the code before the last commit, 3 = jdbc-v2 unit + connection tests
mkdir -p ~/.m2; echo "<toolchains><toolchain><type>jdk</type><provides><version>17</version></provides><configuration><jdkHome>$JAVA_HOME</jdkHome></configuration></toolchain></toolchains>" > ~/.m2/toolchains.xml
export TEST_CLICKHOUSE_IMAGE_VERSION=26.8
if [ $SHARD = 2 ]; then git fetch -q --depth 2 origin "$(git rev-parse HEAD)"; git checkout -q HEAD~1 -- client-v2/src/main; fi
M="mvn --batch-mode --no-transfer-progress -Dmaven.javadoc.skip=true"
P=client-v2; [ $SHARD = 3 ] && P=jdbc-v2
$M -q -DskipTests -pl $P -am install > /tmp/i.log 2>&1 || { tail -40 /tmp/i.log; exit 1; }
rc=0
if [ $SHARD = 1 ]; then $M -pl $P verify > /tmp/t.log 2>&1 || rc=$?
elif [ $SHARD = 2 ]; then $M -pl $P test -Dtest=HttpAPIClientHelperTest > /tmp/t.log 2>&1 || true
else $M -pl $P test > /tmp/t.log 2>&1 || rc=$?; fi
grep -E "Tests run:|ERROR\]|FAIL|BUILD|expected" /tmp/t.log | cut -c1-260 | tail -45; exit $rc
