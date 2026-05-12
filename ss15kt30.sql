create database  StudentManagement;
use  StudentManagement;

create table students (
	student_id varchar(5) primary key ,
    full_name 	varchar(50) not null ,
    total_dept decimal(10,2) default 0 
);


create table subjects (
	subject_id varchar(5) primary key ,
    subject_name varchar(50) not null,
    credits int check (credits > 0)
    );
    
create table grades (
	student_id varchar(5)  ,
    subject_id varchar(5) ,
    score decimal(4,2)  check (score between 0 and 10	),
    foreign key (student_id) references students (student_id),
    foreign key (subject_id) references subjects (subject_id),
    primary key (student_id,subject_id)
);
create table grade_log (
	log_id int primary key auto_increment,
    student_id varchar(5) ,
    old_score decimal(4,2),
    new_score decimal(4,2),
    change_date  datetime default current_timestamp,
    foreign key (student_id) references students (student_id)
);

-- Câu 1 (Trigger - 20đ): Nhà trường yêu cầu điểm số (score) nhập vào hệ thống
-- phải luôn hợp lệ (từ 0 đến 10). Hãy viết một Trigger có tên tg_check_score
-- chạy trước khi thêm (BEFORE INSERT) dữ liệu vào bảng grades.
-- ○ Nếu người dùng nhập score < 0 thì tự động gán về 0.
-- ○ Nếu người dùng nhập score > 10 thì tự động gán về 10


DELIMITER //

create trigger tg_check_score 

before insert on grades 

for each row 

BEGIN 
	IF 	new.score < 0 then 
    set new.score = 0 ;
    elseif
    
		new.score > 10 then 
        set new.score = 10 ;
        
	end if;
	
END//

DELIMITER ;

-- tesst < 0 
insert into grades (student_id, subject_id , score) 
values
	('S02','SJ01',-1);

-- tesst > 10
insert into grades (student_id, subject_id , score) 
values
	('S01','SJ01',11);

-- Câu 2 (Transaction - 20đ): Viết một đoạn script sử dụng Transaction để thêm
-- một sinh viên mới. Yêu cầu đảm bảo tính trọn vẹn "All or Nothing" của dữ
-- liệu:
-- ○ Bắt đầu Transaction.
-- ○ Thêm sinh viên mới vào bảng students: student_id = 'SV02', full_name
-- = 'Ha Bich Ngoc'.
-- ○ Cập nhật nợ học phí (total_debt) cho sinh viên này là 5,000,000.
-- ○ Xác nhận (COMMIT) Transaction

DELIMITER //
create procedure AddNewStudent (
	IN v_student_id varchar(5),
    IN v_full_name varchar(50),
    IN v_total_dept decimal(10,2)
)

BEGIN 

	declare exit handler for SQLEXCEPTION 
	start transaction ;
    
    insert into students(student_id,full_name)
    values (v_student_id,v_full_name);
    
    update students 
    set total_dept = v_total_dept 
    where student_id = v_student_id;
    
    
END//

DELIMITER ;

call AddNewStudent ('S02','Ha Bich Ngoc',5000000);

-- ● Câu 3 (Trigger - 15đ): Để chống tiêu cực trong thi cử, mọi hành động sửa đổi
-- điểm số cần được ghi lại. Hãy viết Trigger tên tg_log_grade_update chạy sau
-- khi cập nhật (AFTER UPDATE) trên bảng grades.
-- ○ Yêu cầu: Khi điểm số thay đổi, hãy tự động chèn một dòng vào bảng
-- grade_log với các thông tin: student_id, old_score (lấy từ OLD),
-- new_score (lấy từ NEW), và change_date là thời gian hiện tại (NOW()).


DELIMITER //

create trigger tg_log_grade_update
after update on grades 

for each row 

BEGIN 
	if old.score <> new.score then 
		insert into grade_log  (student_id,old_score,new_score,change_date)
        values 
        (old.student_id,old.score,new.score,now());
	
    end if;
    
END//

DELIMITER ;

-- test update grades 
update grades 
set score = 9
where student_id = 'S02';

select * from grade_log ;

-- Câu 4 (Transaction & Procedure cơ bản - 15đ): Viết một Stored Procedure
-- đơn giản tên sp_pay_tuition thực hiện việc đóng học phí cho sinh viên 'SV01'
-- với số tiền 2,000,000.
-- ○ Bắt đầu Transaction.
-- ○ Trừ 2,000,000 trong cột total_debt của bảng students (student_id =
-- 'SV01').
-- ○ Kiểm tra logic: Nếu sau khi trừ, total_debt < 0, hãy ROLLBACK để
-- hủy bỏ. Ngược lại, hãy COMMIT

DELIMITER //
CREATE PROCEDURE sp_pay_tuition (
	IN student_id_s varchar(5),
    IN sender_dept decimal(10,2)
)

BEGIN 
	declare total_money decimal(10,2);
	start transaction;
    select 
    total_dept into total_money
    from students 
    where student_id = student_id_s;
    
    update students
    set total_dept = total_dept - sender_dept
    where student_id = student_id_s;
    
    if total_money = 0 then 
    rollback ;
    else 
    commit ;
    end if;
    
END // 

DELIMITER ;

call sp_pay_tuition ('S01',2000000);

-- Câu 5 (Trigger nâng cao - 30đ): Viết Trigger tên tg_prevent_pass_update.
-- ○ Quy tắc nghiệp vụ: Sinh viên đã qua môn (Điểm cũ >= 4.0) thì không
-- được phép sửa điểm nữa để đảm bảo tính minh bạch.
-- ○ Yêu cầu: Viết trigger BEFORE UPDATE trên bảng grades. Nếu điểm
-- cũ (OLD.score) >= 4.0, hãy hủy thao tác cập nhật bằng cách phát sinh
-- lỗi (Sử dụng SIGNAL SQLSTATE với thông báo lỗi tùy ý)
DELIMITER //

CREATE TRIGGER tg_prevent_pass_update 

BEFORE UPDATE ON GRADES 

FOR EACH ROW 

BEGIN 
	IF OLD.score  > 4
    THEN signal sqlstate '45000'
    set message_text = 'Loi:diem khong duoc sua lai';
    end if;
END//

DELIMITER ;

update grades
set score = 10
where student_id = 'S01';