#!/bin/bash

source ./find_tomcat.sh

echo "WEB-16 웹 서비스 헤더 정보 노출 제한"

VULN=0

CONF=$(awk -v RS='<!--|-->' 'NR%2' "$SERVER_XML" | tr '\n' ' ')
CONNECTORS=$(echo "$CONF" | grep -o '<Connector [^>]*>')
VALVE=$(echo "$CONF" | grep -o '<Valve [^>]*ErrorReportValve[^>]*>')

if echo "$CONNECTORS" | grep -q 'xpoweredBy="true"'; then
    echo "xpoweredBy=true 설정 존재"
    VULN=1
fi

if [ -z "$VALVE" ]  || ! echo "$VALVE" | grep -q 'showReport="false"' \
                    || ! echo "$VALVE" | grep -q 'showServerInfo="false"'; then
    echo "ErrorReportValve 미설정 또는 showReport/showServerInfo 설정이 false가 아님"
    VULN=1
fi

SERVER=$(echo "$CONNECTORS" | grep -o ' server="[^"]*"' | cut -d'"' -f2)

if [ -n "$SERVER" ]; then
    echo "server 속성 : $(echo $SERVER)"
    if echo "$SERVER" | grep -qiE 'tomcat|coyote|[0-9]+\.[0-9]+'; then
        VULN=1
    fi

    
    else VERSION=$("$TOMCAT_HOME/bin/version.sh" 2>/dev/null | grep 'Server number' | awk '{print $3}')
        if [ -z "$VERSION" ]; then
            VERSION=$(unzip -p "$TOMCAT_HOME/lib/catalina.jar" org/apache/catalina/util/ServerInfo.properties 2>/dev/null \
                | grep 'server.number' | cut -d'=' -f2 | tr -d '\r')
        fi

        echo "server 속성 없음, 톰캣 버전: ${VERSION:-확인 실패}"

        MAJOR=$(echo "$VERSION" | cut -d'.' -f1)
        MINOR=$(echo "$VERSION" | cut -d'.' -f2)
        if [ -n "$VERSION" ] && { [ "$MAJOR" -lt 8 ] || { [ "$MAJOR" -eq 8 ] && [ "$MINOR" -lt 5 ]; }; }; then
            VULN=1
        fi
    fi

if [ "$VULN" -eq 1 ]; then
    echo "취약: 웹 서비스 헤더 또는 에러 페이지에 서버 정보가 노출됩니다."
    exit 1
elif [ -z "$SERVER" ] && [ -z "$VERSION" ]; then
    echo "점검불가: 톰캣 버전을 확인할 수 없습니다."
    exit 2
else
    echo "양호: 웹 서비스 헤더 정보 노출이 제한되어 있습니다."
    exit 0
fi