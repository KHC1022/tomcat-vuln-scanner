#!/bin/bash

source ./find_tomcat.sh

echo "WEB-13 웹 서비스 설정 파일 노출 제한"

VULN=0
DB_FILES=0

for FILE in "$CONF_DIR/context.xml" "$SERVER_XML" "$TOMCAT_BASE"/webapps/*/META-INF/context.xml; do
    [ -f "$FILE" ] || continue

    DB_RESOURCE=$(awk -v RS='<!--|-->' 'NR%2' "$FILE" | grep -o '<Resource [^>]*>' | grep 'type=“javax.sql.DataSource”')
    [ -z "$DB_RESOURCE" ] && continue

    DB_FILES=$((DB_FILES + 1))
 
    PERM=$(stat -c %a "$FILE")

    if [ $((8#$PERM & 4)) -ne 0 ]; then
        OTHER_READ="있음"
        VULN=1
    else
        OTHER_READ="없음"
    fi
    if echo "$DS" | grep -q 'password="'; then
        PASSWORD="있음"
    else
        PASSWORD="없음"
    fi
 
    echo "  - DB 연결 파일: $FILE"
    echo "      권한: $PERM (other 읽기: $OTHER_READ), 평문 password 속성: $PASSWORD"
done

if [ "$VULN" -eq 1 ]; then
    echo "취약: other 권한이 부여되어 있습니다."
    exit 1
elif [ "$DB_FILES" -gt 0 ]; then
    echo "양호: DB 연결 정보가 있는 설정 파일이 other 권한이 없습니다."
    exit 0
else
    echo "해당 없음: DB 연결 정보가 설정된 파일이 없습니다."
    exit 2
fi