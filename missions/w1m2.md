# W1M2 — 가상 Ubuntu 기반 MySQL 실습 환경

맥의 Jupyter Notebook에서 UTM으로 실행한 Ubuntu Server VM의 MySQL에 접속해 CRUD, 외래키, 트랜잭션을 실습했다. 실습 과정과 실행 결과는 `W1M2.ipynb`에 기록했다.

## 환경

| 항목 | 구성 |
| --- | --- |
| 호스트 | macOS, Apple Silicon (`arm64`) |
| 가상화 | UTM(QEMU·Hypervisor), ARM64 Ubuntu |
| 게스트 OS | Ubuntu Server 26.04.1 LTS |
| 가상 메모리 | 4 GiB (UTM 설정값) |
| 가상 디스크 | 20 GiB (UTM 설정값) |
| 게스트 CPU | `nproc`: 5개 |
| Ubuntu에서 확인한 메모리 | 총 3.3 GiB, 사용 가능 2.4 GiB (`free -h`) |
| Ubuntu의 `/` 파일시스템 | 9.8 GiB 중 5.2 GiB 여유 (`df -h /`) |
| MySQL | 8.4.13-0ubuntu0.26.04.1 |
| 접속 | 맥 Jupyter → PyMySQL → Ubuntu VM의 MySQL (`softeer` DB) |

환경 확인 명령: `cat /etc/os-release`, `nproc`, `free -h`, `df -h /`, `ip -br addr`, `mysql --version`. 가상 디스크 20 GiB 중 Ubuntu가 `/` 파일시스템에 할당한 공간은 9.8 GiB라 두 수치가 다르다.

## 네트워크 구성과 선택 이유

UTM의 **Shared Network**를 선택했다. 맥은 가상망에서 `192.168.64.1`, Ubuntu VM의 `enp0s1`은 `192.168.64.2/24`를 받았다. 맥에서 VM IP로 SSH(22)와 MySQL(3306)에 직접 접속할 수 있고, VM은 맥의 인터넷 연결을 이용해 `apt`로 패키지를 설치할 수 있어서 이 모드를 골랐다.

**포트포워딩**은 맥의 특정 포트로 온 연결을 VM의 포트로 넘기는 규칙이다(예: 맥 `13306` → VM `3306`). 일부 NAT 구성에서는 맥에서 VM으로 들어가는 연결을 위해 필요하다. 이번 Shared Network에서는 맥이 `192.168.64.2:3306`에 직접 접속했으므로 추가하지 않았다. `nc -vz 192.168.64.2 3306`과 주피터의 `SELECT VERSION(), DATABASE()`로 연결을 확인했다. VM IP가 바뀌면 `hostname -I`로 다시 확인한다.

## 설치·설정에 사용한 주요 명령

Ubuntu Server ARM64 ISO를 UTM의 가상화(`Virtualize`) 모드에 연결해 설치했다. 설치 과정에서 OpenSSH Server를 선택했다. Ubuntu VM 안에서 다음을 실행했다.

```bash
cat /etc/os-release
hostname -I
systemctl is-active ssh
sudo apt update
sudo apt install mysql-server
mysql --version
systemctl is-active mysql
sudo mysql_secure_installation
sudo mysql
```

`mysql_secure_installation`에서 MEDIUM 비밀번호 정책을 선택하고 익명 사용자·테스트 DB를 제거했으며 root 원격 로그인을 막았다. `sudo mysql`로 접속해 `softeer` DB와 실습 계정을 만들었다. 이 계정은 맥의 `192.168.64.1`에서 접속할 수 있고 `softeer` DB에만 권한이 있다.

```sql
CREATE DATABASE softeer CHARACTER SET utf8mb4;
CREATE USER 'softeer_app'@'192.168.64.1' IDENTIFIED BY '<직접 지정한 비밀번호>';
GRANT ALL PRIVILEGES ON softeer.* TO 'softeer_app'@'192.168.64.1';
SHOW GRANTS FOR 'softeer_app'@'192.168.64.1';
```

`/etc/mysql/mysql.conf.d/mysqld.cnf`의 `bind-address`를 `127.0.0.1`에서 VM IP `192.168.64.2`로 변경하고 MySQL을 재시작했다.

```bash
sudo nano /etc/mysql/mysql.conf.d/mysqld.cnf
sudo systemctl restart mysql
systemctl is-active mysql
sudo ss -tlnp | grep ':3306'
```

맥에서는 Python 가상환경에 PyMySQL과 python-dotenv를 설치했다. 실제 비밀번호가 있는 `.env`는 프로젝트 상위 폴더에 두고 Git에서 제외한다. `W1M2/`의 노트북은 현재 폴더나 상위 폴더의 `.env`를 찾는다. 제출할 때는 값이 비어 있는 `.env.example`을 함께 둔다.

```bash
cd ~/Documents/softier-sql
source .venv/bin/activate
python -m pip install pymysql python-dotenv
jupyter notebook
```

## 겪은 문제와 해결

1. **맥에서 MySQL에 접속할 주소:** 처음 `ss` 결과는 `127.0.0.1:3306`이었다. MySQL이 Ubuntu 내부의 연결만 받고 있다는 뜻이다. `bind-address`를 VM IP로 바꿔 재시작한 뒤, Ubuntu의 `ss`로 수신 주소 → 맥의 `nc`로 포트 연결 → PyMySQL로 계정 로그인을 차례로 확인했다.
2. **비밀번호 정책 오류:** MySQL 실습 계정 생성 시 짧거나 대문자가 없는 비밀번호가 거부됐다. MEDIUM 정책의 영문 대·소문자, 숫자, 특수문자 조건을 확인하고 다시 설정했다. 실제 비밀번호는 제출 파일에 기록하지 않았다.

## 실습하며 헷갈렸던 개념

- **각 프로그램의 역할:** UTM은 가상 컴퓨터를 만들고 Ubuntu Server는 그 안에서 실행된다. Ubuntu의 `mysqld`가 DB 서버다. Ubuntu의 `mysql` 명령과 맥의 PyMySQL은 이 서버에 요청을 보내는 클라이언트다. UTM 화면에서 명령을 치든 맥에서 SSH로 접속하든 실행 위치는 같은 Ubuntu다.
- **`localhost`와 `venv`:** `localhost`는 현재 명령을 실행하는 컴퓨터 자신이다. 맥의 Jupyter에서 VM에 접속할 때는 VM IP를 쓴다. 맥의 `.venv`는 Python 패키지만 프로젝트별로 분리하며, Ubuntu VM과는 별개다.
- **테이블을 다시 만들 때:** `CREATE TABLE IF NOT EXISTS`는 이미 있는 테이블을 변경하지 않는다. 열·제약조건 수정은 `ALTER TABLE`로 처리한다. `CREATE TABLE` 등 DDL은 MySQL에서 암묵적으로 커밋되어 `rollback()` 대상이 아니다.
- **값 전달과 데이터 삭제:** 입력값은 f-string으로 SQL에 붙이지 않고 `%s` 파라미터로 전달한다. `ON DELETE RESTRICT`는 주문이 남은 회원의 삭제를 막는다. 이번에는 주문을 먼저 삭제했지만 이력을 보존해야 한다면 회원의 탈퇴 상태를 기록하는 논리 삭제를 고려한다.

## 실습 결과

`W1M2.ipynb`에서 회원 5명·주문 10건을 입력하고 조회·수정·삭제했다. `UNIQUE`, `ON DELETE RESTRICT`, 파라미터 바인딩, `rollback`과 `autocommit` 차이를 실행 결과로 확인했다.



팀 활동 요구사항
각자 고른 가상화 도구와 네트워크 모드를 공유하고, 장단점을 비교한다. -> pass

실무에서는 DB를 VM, 컨테이너, 관리형 서비스(AWS RDS 등) 중 어디에 올리는가? 상황별로 어떤 선택이 맞는지 토의한다. -> 보통은 aws의 eks. eks와 rds 사용 시 차이점에 대해 이야기 함.

삭제 방식(물리 삭제와 논리 삭제)을 각자 어떻게 골랐는지, 데이터 엔지니어 관점에서 어떤 방식이 나은지 이야기한다. -> 각자 고른 이유에 대해 논의. 비즈니스 상황을 고려하여 방식을 선택해야한다 결론 냄.