# clickhouse-java clickhouse-jdbc (v1): --java 17 --shards 3; 0 = unit, 1 = verify against ClickHouse, 2 = new tests on the parser before the last commit
mkdir -p ~/.m2; echo "<toolchains><toolchain><type>jdk</type><provides><version>17</version></provides><configuration><jdkHome>$JAVA_HOME</jdkHome></configuration></toolchain></toolchains>" > ~/.m2/toolchains.xml
export TEST_CLICKHOUSE_IMAGE_VERSION=26.8
if [ $SHARD = 2 ]; then git fetch -q --depth 2 origin "$(git rev-parse HEAD)"; git checkout -q HEAD~1 -- clickhouse-jdbc/src/main; fi
M="mvn --batch-mode --no-transfer-progress -Dmaven.javadoc.skip=true"
$M -q -DskipTests -pl clickhouse-jdbc -am install > /tmp/i.log 2>&1 || { tail -40 /tmp/i.log; exit 1; }
rc=0
if [ $SHARD = 1 ]; then $M -pl clickhouse-jdbc verify > /tmp/t.log 2>&1 || rc=$?
elif [ $SHARD = 0 ]; then $M -pl clickhouse-jdbc test > /tmp/t.log 2>&1 || rc=$?
else $M -pl clickhouse-jdbc verify -Dtest=ClickHouseSqlParserFacadeTest -Dit.test=ClickHouseStatementTest#testParametersNamedLikeJdbcEscapes+testJdbcEscapeSyntax -Dmaven.test.failure.ignore=true > /tmp/t.log 2>&1 || true; fi
grep -E "Tests run:|ERROR\]|FAIL|BUILD|expected" /tmp/t.log | cut -c1-260 | tail -45; exit $rc
