#!/bin/bash

source ./find_tomcat.sh

echo "WEB-22 에러 페이지 관리"

VULN=0
ERROR_PAGE=0
ERROR_VALUE=0

WEB_XML="$CONF_DIR/web.xml"

CONF=$(awk -v RS='<!--|-->' 'NR%2' "$SERVER_XML" | tr '\n' ' ')
VALVE=$(echo "$CONF" | grep -o '<Valve [^>]*ErrorReportValve[^>]*>')

if awk -v RS='<!--|-->' 'NR%2' "$WEB_XML" 2>/dev/null | grep -q '<error-page>'; then
    echo "전역 에러 페이지 설정 있음: $WEB_XML"
else
    APPS=0
    for FILE in "$TOMCAT_BASE"/webapps/*/WEB-INF/web.xml; do
        [ -r "$FILE" ] || continue
        APPS=$((APPS + 1))
        if ! awk -v RS='<!--|-->' 'NR%2' "$FILE" | grep -q '<error-page>'; then
            echo "에러 페이지 없음: $FILE"
            ERROR_PAGE=1
        fi
    done

    if [ "$APPS" -eq 0 ]; then
        echo "에러 페이지 없음: $WEB_XML"
        ERROR_PAGE=1
    fi
fi

if [ -z "$VALVE" ] || ! echo "$VALVE" | grep -q 'showReport="false"' \
                   || ! echo "$VALVE" | grep -q 'showServerInfo="false"'; then
    echo "ErrorReportValve 미설정 또는 showReport/showServerInfo 설정이 false가 아님"
    ERROR_VALUE=1
fi

if [ "$ERROR_PAGE" -eq 1 ] || [ "$ERROR_VALUE" -eq 1 ]; then
    VULN=1
fi

if [ "$VULN" -eq 1 ]; then
    echo "취약: 웹 서비스 에러 페이지가 별도로 지정되지 않거나 에러 발생 시 중요 정보가 노출되어 있습니다."
    exit 1
else
    echo "양호: 웹 서비스 에러 페이지가 별도로 지정되어 있습니다."
    exit 0
fi