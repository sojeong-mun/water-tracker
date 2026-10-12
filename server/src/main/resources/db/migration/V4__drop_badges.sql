-- 배지 기능 제거. 두 테이블 사이에 FK는 없고, 인덱스는 테이블과 함께 삭제된다.
drop table if exists badges;
drop table if exists badge_templates;
