# 리눅스 기초 복습 카드
**DB에 접속한다**는 말은 클라이언트가 서버의 주소와 포트로 연결해 인증을 받고, 실행 중인 프로그램에 데이터 처리를 요청한다는 뜻이다. 서버를 종료해도 디스크에 저장된 데이터는 남는다.

## 접속 실패 시 어디까지 성공했을까?

|질문|확인할 곳|해석|
|---|---|---|
|서버가 실행 중인가?|Ubuntu에서 `systemctl status mysql`, `pgrep -x mysqld`|서비스 상태와 프로세스 번호(PID)를 확인한다.|
|TCP 연결을 기다리나?|`sudo ss -ltnp 'sport = :3306'`|LISTEN과 담당 프로그램을 본다. 3306은 기본 포트다.|
|어디서 받을 수 있나?|ss의 Local Address|127.0.0.1이면 VM 내부 전용이다. 0.0.0.0이면 모든 로컬 IPv4 주소에서 대기한다.|
|Mac에서 VM까지 닿나?|Mac에서 `nc -vz VM_IP 3306`의 VM_IP를 실제 주소로 교체|성공하면 TCP 연결까지 확인한 것이다. 시간 초과면 IP, 가상 네트워크와 방화벽을 점검한다.|
|인증에 실패했나?|MySQL 관리자 세션에서 `SELECT User, Host FROM mysql.user;`|Access denied라면 사용자명, 접속 출발지와 암호를 확인한다.|
|왜 중단됐나?|`sudo journalctl -u mysql -n 40 --no-pager`|최근 로그에서 실패 시각과 원인을 대조한다.|

**공간 부족**이 의심되면 `df -h /var/lib/mysql`로 해당 파일시스템의 여유 공간을 보고 `sudo du -sh /var/lib/mysql`로 디렉터리 사용량을 본다. 실제 데이터 경로는 MySQL에서 `SELECT @@datadir;`로 확인한다.

## CSV 한 줄을 따라가 보기

노트북의 대여 기록에서 가장 인기 있는 대여소를 찾는다.

```bash
tail -n +2 rentals.csv | cut -d, -f3 | sort | uniq -c | sort -rn | head -n 1
```

|단계|남는 것|SQL과 연결|
|---|---|---|
|tail -n +2|헤더를 뺀 8행|데이터 행만 입력|
|cut -d, -f3|출발 대여소 8개|SELECT rent_station|
|sort → uniq -c|같은 값을 붙여서 센 3개 그룹|GROUP BY와 COUNT(*)|
|sort -rn → head -n 1|4 ST-001|ORDER BY 건수 DESC와 LIMIT 1|

**직접 확인** · 첫 sort를 빼면 떨어져 있는 같은 값이 따로 집계된다. 마지막 sort를 빼면 대여소 이름 순으로 남는다. 이 예제에서는 이름순 첫 대여소가 우연히 1위다. 4열인 반납지로 바꾸면 차이가 드러난다.

- `|`는 다음 명령으로 전달하고 `>`는 파일을 덮어쓰며 `>>`는 끝에 추가한다.
- `awk -F, 'NR > 1 && $3 == $4' rentals.csv`는 출발과 반납 장소가 같은 3행을 출력한다.
- `wc -l`은 줄바꿈 수를 센다. 이 파일은 헤더까지 9줄이다.

[리눅스 기초 실습 노트북](linux/리눅스_기초.ipynb)
