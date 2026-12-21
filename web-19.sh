#!/bin/bash

source ./find_tomcat.sh

echo "WEB-19 웹 서비스 SSI(Server Side Includes) 사용 제한"

VULN=0

WEB_XML="$CONF_DIR/web.xml"

if [ ! -r "$WEB_XML" ]; then
    echo " [점검불가] web.xml을 읽을 수 없음: ${WEB_XML:-경로 미설정}"
    exit 2
fi

for FILE in "$WEB_XML" "$TOMCAT_BASE"/webapps/*/WEB-INF/web.xml; do
    [ -r "$FILE" ] || continue  

    FOUND=$(awk -v RS='<!--|-->' 'NR%2' "$FILE" \
        | grep -oE 'org\.apache\.catalina\.ssi\.(SSIServlet|SSIFilter)' | sort -u)

    if [ -n "$FOUND" ]; then
        echo " SSI 설정 활성화 : $FILE"
        echo "$FOUND" | sed 's/^/   - /'
        VULN=1
    fi
done

if [ "$VULN" -eq 1 ]; then
    echo " 취약: 웹 서비스 SSI 사용 설정이 활성화되어 있습니다." 
else
    echo " 양호: 웹 서비스 SSI 사용 설정이 비활성화되어 있습니다."
fi