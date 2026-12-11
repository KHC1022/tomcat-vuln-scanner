#!/bin/bash

source ./find_tomcat.sh

echo "WEB-17 웹 서비스 가상 디렉터리 삭제"

VULN=0
MANUAL=0

CONF=$(awk -v RS='<!--|-->' 'NR%2' "$SERVER_XML" | tr '\n' ' ')

APP_BASE=$(echo "$CONF" | grep -o 'appBase="[^"]*"' | head -n1 | cut -d'"' -f2)
APP_BASE=${APP_BASE:-webapps}
case "$APP_BASE" in /*) ;; *) APP_BASE="$TOMCAT_BASE/$APP_BASE" ;; esac
APP_REAL=$(realpath -m "$APP_BASE")

LIST=""

CONTEXTS=$(echo "$CONF" | grep -o '<Context [^>]*>')
while read -r C; do
    [ -z "$C" ] && continue
    P=$(echo "$C" | grep -o ' path="[^"]*"' | cut -d'"' -f2)
    D=$(echo "$C" | grep -o 'docBase="[^"]*"' | cut -d'"' -f2)
    LIST+="${P:-/}|$D|$SERVER_XML"$'\n'
done <<< "$CONTEXTS"

for FILE in "$CONF_DIR"/Catalina/localhost/*.xml; do
    [ -f "$FILE" ] || continue
    NAME=$(basename "$FILE" .xml)
    [ "$NAME" = "ROOT" ] && URL="/" || URL="/$NAME"
    D=$(grep -o 'docBase="[^"]*"' "$FILE" | cut -d'"' -f2)
    LIST+="$URL|$D|$FILE"$'\n'
done

while IFS='|' read -r URL D SRC; do
    [ -z "$URL" ] && continue

    case "$D" in /*) ;; *) D="$APP_BASE/$D" ;; esac
    REAL=$(realpath -m "$D")

    case "$REAL/" in
        "$APP_REAL"/*) echo "  - [수동 확인] $URL → $REAL ($SRC)"; MANUAL=1 ;;
        *)             echo "  - [취약] $URL → $REAL ($SRC)";      VULN=1 ;;
    esac
done <<< "$LIST"

for FILE in "$TOMCAT_BASE"/webapps/*/META-INF/context.xml; do
    [ -f "$FILE" ] && echo "  - [참고] $FILE"
done

if [ "$VULN" -eq 1 ]; then
    echo "취약: appBase 밖의 디렉터리를 가리키는 가상 디렉터리가 존재합니다."
    exit 1
elif [ "$MANUAL" -eq 1 ]; then
    echo "수동 확인: appBase 안의 가상 디렉터리가 존재합니다. (불필요 여부 확인 필요)"
    exit 2
else
    echo "양호: 가상 디렉터리가 존재하지 않습니다."
    exit 0
fi