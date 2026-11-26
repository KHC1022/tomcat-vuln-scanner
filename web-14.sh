#!/bin/bash

source ./find_tomcat.sh

echo "WEB-14 웹 서비스 경로 내 파일의 접근 통제"

VULN=0

CONF=$(awk -v RS='<!--|-->' 'NR%2' "$SERVER_XML")
APP_BASE=$(echo "$CONF" | grep -o 'appBase="[^"]*"' | cut -d '"' -f2)
DOC_BASE=$(echo "$CONF" | grep -o 'docBase="[^"]*"' | cut -d '"' -f2)

[ -z "$APP_BASE" ] && APP_BASE="webapps"

FOUND=$(find "$CONF_DIR" -maxdepth 0 -perm /007 -printf '%p %m\n')

FOUND+=$'\n'$(find "$CONF_DIR" -type f -perm /006 -printf '%p %m\n')

PATHS=""
for P in $APP_BASE; do
    case "$P" in /*) ;; *) P="$TOMCAT_BASE/$P" ;; esac
    PATHS="$PATHS $P"
done

APP_DIR=$(echo $PATHS | awk '{print $1}')        
for P in $DOC_BASE; do
    case "$P" in /*) ;; *) P="$APP_DIR/$P" ;; esac
    PATHS="$PATHS $P"
done

for P in $PATHS; do
    if [ ! -e "$P" ]; then
        echo "  - 경로 없음: $P"
        continue
    fi
    echo "  - 점검 경로: $P"
    FOUND+=$'\n'$(find "$P" ! -type l -perm /002 -printf '%p %m\n')
done

FOUND=$(echo "$FOUND" | sed '/^$/d' | sort -u)

if [ -n "$FOUND" ]; then
    VULN=1
    COUNT=$(echo "$FOUND" | wc -l)
    echo "$FOUND" | head -n 10 | sed 's/^/  - 권한 과다: /'
    [ "$COUNT" -gt 10 ] && echo "  - 외 $((COUNT - 10))개"
fi

if [ "$VULN" -eq 1 ]; then
    echo "취약: 설정 파일 또는 웹 서비스 경로에 다른 사용자(other) 권한이 있습니다."
    exit 1
else
    echo "양호: 설정 파일 및 웹 서비스 경로의 권한이 적절합니다."
    exit 0
fi