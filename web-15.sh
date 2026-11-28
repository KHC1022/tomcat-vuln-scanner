#!/bin/bash

source ./find_tomcat.sh

echo "WEB-15 웹 서비스의 불필요한 스크립트 매핑 제거"

VULN=0

WEB_XML="$CONF_DIR/web.xml"
if [ ! -f "$WEB_XML" ]; then
    echo "$WEB_XML 파일이 존재하지 않습니다."
    exit 2
fi

for FILE in "$WEB_XML" "$TOMCAT_BASE"/webapps/*/WEB-INF/web.xml; do
    [ -f "$FILE" ] || continue
    
    FOUND=$(awk -v RS='<!--|-->' 'NR%2' "$FILE" \
    | grep -oE 'org\.apache\.catalina\.(servlets\.CGIServlet|ssi\.SSIServlet|ssi\.SSIFilter)' | sort -u)
    if [ -n "$FOUND" ]; then
        echo " 불필요한 스크립트 매핑 활성화 : $FILE"
        echo "$FOUND " | sed 's/^/  /'
        VULN=1
    fi
done

if [ "$VULN" -eq 1 ]; then
    echo "취약: 불필요한 스크립트 매핑이 활성화되어 있습니다."
    exit 1
else
    echo "양호: 불필요한 스크립트 매핑이 존재하지 않습니다."
    exit 0
fi