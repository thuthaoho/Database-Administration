--------------------------R3.1------------------------------
--R3.1 Đề ra chính sách bảo mật phù hợp cho cơ sở dữ liệu và thực thi chúng. 
--a.1 Xác thực tạo Admin
--B1: TẠO LOGIN ADMIN
CREATE LOGIN Admin_login 
WITH PASSWORD = 'Admin@123',  
     CHECK_POLICY = ON,        
     CHECK_EXPIRATION = ON
--B2: TẠO USER CHO ADMIN ÁNH XẠ VỚI LOGIN ĐÃ TẠO Ở SERVER
CREATE USER Admin_user FOR LOGIN Admin_login

--a.2 Xác thực tạo Quản lý
--B1: TẠO LOGIN CHO QUẢN LÝ
CREATE LOGIN Quanly_login 
WITH PASSWORD = 'QuanLy@123',  
     CHECK_POLICY = ON,        
     CHECK_EXPIRATION = ON
--B2: TẠO USER CHO QUẢN LÝ ÁNH XẠ VỚI LOGIN ĐÃ TẠO Ở SERVER
CREATE USER Quanly_user FOR LOGIN Quanly_login

--a.3 Xác thực tạo Nhân viên
--B1: TẠO LOGIN CHO NHÂN VIÊN
CREATE LOGIN NhanVien_login 
WITH PASSWORD = 'Nhanvien@123',  
     CHECK_POLICY = ON,        
     CHECK_EXPIRATION = ON
--B2: TẠO USER CHO NHÂN VIÊN ÁNH XẠ VỚI LOGIN ĐÃ TẠO Ở SERVER
CREATE USER NhanVien_user FOR LOGIN NhanVien_login

--a.4 KIỂM TRA ÁNH XẠ
SELECT 
    l.name AS LoginName, 
    u.name AS UserName, 
    d.name AS DatabaseName
FROM sys.server_principals l
JOIN sys.database_principals u ON l.sid = u.sid
JOIN sys.databases d ON d.database_id = DB_ID()

--b. Phân quyền theo 3 tầng kết hợp 3 role
--bước 1: Tạo role tương ứng trong database
CREATE ROLE Admin_role
CREATE ROLE QuanLy_role
CREATE ROLE NhanVien_role

--bước 2: Thêm user vào role
ALTER ROLE Admin_role ADD MEMBER Admin_user
ALTER ROLE QuanLy_role ADD MEMBER QuanLy_user
ALTER ROLE NhanVien_role ADD MEMBER NhanVien_user

--bước 3: Admin được quyền quản lý server
GRANT ALTER ANY LOGIN TO Admin_login
GRANT CREATE ANY DATABASE TO Admin_login
GRANT VIEW SERVER STATE TO Admin_login

--bước 4: 
-- Admin_user Full quyền trên database
GRANT CONTROL ON DATABASE::nhom6 TO Admin_role
-- QuanLy_user được thao tác dữ liệu, không thay đổi cấu trúc database
GRANT SELECT, INSERT, UPDATE, DELETE TO QuanLy_role
DENY CREATE TABLE TO QuanLy_role
DENY ALTER ANY SCHEMA TO QuanLy_role

--bước 5: Nhân viên chỉ có quyền cần thiết trên từng bảng
GRANT SELECT ON HANGHOA TO NhanVien_role

GRANT SELECT, INSERT ON HD_BAN TO NhanVien_role
GRANT SELECT, INSERT ON CHITIET_BAN TO NhanVien_role
GRANT SELECT, INSERT ON KHACHHANG TO NhanVien_role

GRANT SELECT, INSERT ON HD_NHAP TO NhanVien_role
GRANT SELECT, INSERT ON CHITIET_NHAP TO NhanVien_role
GRANT SELECT, INSERT ON NHACUNGCAP TO NhanVien_role

-- Không cho phép truy cập bảng công nợ
DENY SELECT ON SONO TO NhanVien_role
DENY SELECT ON CHITIET_NO TO NhanVien_role
DENY SELECT ON THANHTOAN_NO TO NhanVien_role

--bước 6: Kiểm tra các quyền đã cấp
SELECT dp1.name AS DatabaseRoleName, dp2.name AS DatabaseUserName
FROM sys.database_role_members AS drm
JOIN sys.database_principals AS dp1 ON drm.role_principal_id = dp1.principal_id
JOIN sys.database_principals AS dp2 ON drm.member_principal_id = dp2.principal_id
WHERE dp1.name LIKE '%role'
ORDER BY dp1.name, dp2.name

--c. Mã hoá dữ liệu dùng phương pháp Column-level Encryption
--Bước 1: Tạo master key
CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'Password@123'
--Sao lưu master key
BACKUP SERVICE MASTER KEY 
TO FILE = 'C:\Backup\masterkey.bak'  
ENCRYPTION BY PASSWORD = 'StrongPassword@123'

--Bước 2: Tạo Certificate
CREATE CERTIFICATE Cert_SDT
WITH SUBJECT = 'Certificate to encrypt SDT columns'
--Sao lưu certificate
BACKUP CERTIFICATE Cert_SDT 
TO FILE = 'C:\backup\Nhom6_Cert_SDT.cer'
WITH PRIVATE KEY (	FILE = 'C:\backup\Nhom6_Cert_SDT_PrivateKey.pvk',
					ENCRYPTION BY PASSWORD = 'PrivateKeyPassword@123')

-- Bước 3: Tạo Symmetric Key
CREATE SYMMETRIC KEY SymKey_SDT
WITH ALGORITHM = AES_256
ENCRYPTION BY CERTIFICATE Cert_SDT

--Bước 4: Mã hoá dữ liệu và giải mã
-- Thêm cột mới lưu dữ liệu đã mã hoá
ALTER TABLE NHANVIEN ADD SDT_Enc VARBINARY(128)
ALTER TABLE KHACHHANG ADD SDT_Enc VARBINARY(128)
ALTER TABLE NHACUNGCAP ADD SDT_Enc VARBINARY(128)
-- Mã hoá dữ liệu và lưu vào cột mới
OPEN SYMMETRIC KEY SymKey_SDT DECRYPTION BY CERTIFICATE Cert_SDT
UPDATE NHANVIEN
SET SDT_Enc = EncryptByKey(Key_GUID('SymKey_SDT'), SDT)
UPDATE KHACHHANG
SET SDT_Enc = EncryptByKey(Key_GUID('SymKey_SDT'), SDT)
UPDATE NHACUNGCAP
SET SDT_Enc = EncryptByKey(Key_GUID('SymKey_SDT'), SDT)
CLOSE SYMMETRIC KEY SymKey_SDT
--Giải mã dữ liệu khi cần xem
OPEN SYMMETRIC KEY SymKey_SDT DECRYPTION BY CERTIFICATE Cert_SDT
SELECT MANV, TENNV, CONVERT(VARCHAR, DecryptByKey(SDT_Enc)) AS SDT
FROM NHANVIEN
CLOSE SYMMETRIC KEY SymKey_SDT

--d. Giám sát và kiểm tra nhật ký truy cập
--d.1 Ghi lại tất cả các thao tác truy cập, chỉnh sửa, xóa dữ liệu
--Bước 1: Tạo thư mục để lưu file Audit Log
exec xp_create_subdir 'C:\AuditLogs'

--Bước 2: Tạo Server Audit để ghi lại sự kiện 
create server audit Audit_Server_Nhom6 
to file (filepath = 'C:\AuditLogs\', maxsize = 10 MB)
with (queue_delay = 1000, on_failure = continue)

--Bước 3:  Bật Audit lên để bắt đầu ghi nhận hành vi
alter server audit Audit_Server_Nhom6 
with (state = on)

--Bước 4: Ghi lại tất cả hành vi xem/thêm/sửa/xóa dữ liệu và ghi lại hành vi thực thi các thủ tục trên database nhom6
use nhom6
go
create database audit specification Audit_Spec_Nhom6
for server audit Audit_Server_Nhom6
add (select, insert, update, delete on database::nhom6 by public),
add (execute on database::nhom6 by public)
with (state = on)

--d.2 Theo dõi hành vi bất thường (các lần đăng nhập thất bại)
--Bước 1: Tạo Server Audit để ghi lại sự kiện 
create server audit Audit_Login_Failed_nhom6
to file (filepath = 'C:\AuditLogs\')
with (queue_delay = 1000, on_failure = continue)

--Bước 2: Bật Server Audit
alter server audit Audit_Login_Failed_nhom6 
with (state = on)

--Bước 3: Tạo Server Audit Specification để theo dõi các sự kiện đăng nhập thất bại
create server audit specification Audit_Login_Failed_Spec_nhom6
for server audit Audit_Login_Failed_nhom6
add (failed_login_group)
with (state = on)
--------------------------R3.2------------------------------
use nhom6
create table ACTIVITYLOG
(
	LOG_ID INT IDENTITY(1,1) PRIMARY KEY,
	ACTION NVARCHAR(50),         	-- Tên hành động hoặc tên stored procedure
	DESCRIPTION NVARCHAR(255),   	-- Mô tả chi tiết
	USERNAME NVARCHAR(100),      	-- Người thực hiện (lấy từ suser_sname())
	LOG_TIME DATETIME DEFAULT GETDATE()  -- Thời gian ghi log
)

--1a. Tạo stored procedure xử lý dữ liệu nhân viên
go                                                   	                 	
create or alter procedure dbo.insert_NHANVIEN 	@TENNV nvarchar(50),
												@DCHI nvarchar(80),
												@SDT varchar(10),
												@MANV varchar(10) output
as
begin
	set nocount on
    --kiểm tra đầu vào
	if @TENNV is null or @TENNV = ''
	begin
        raiserror(N'Tên nhân viên không được để trống', 16, 1);
    	return -1
	end
       	set @MANV = dbo.fMaNV()
    --ghi nhật ký hoạt động
	insert into activitylog (action, description, username)
	values (N'insert_nhanvien', N'thêm nhân viên mới: ' + @TENNV, suser_sname())
 
	insert into NHANVIEN(MANV, TENNV, DCHI, SDT)
	values (@MANV, @TENNV, @DCHI, @SDT)
	return 0
end
---test
GO
declare @TENNV nvarchar(50) = 'huynh thi bao minh',
		@DCHI nvarchar(80) = 'abc',
		@SDT varchar(10) = '0789822018',
		@MANV varchar(10)
exec dbo.insert_NHANVIEN	@TENNV,
							@DCHI,
							@SDT,
							@MANV output
SELECT * FROM ACTIVITYLOG
select * from NHANVIEN

--1b. Tạo thủ tục để trả về dữ liệu nhân viên
go
create or alter procedure dbo.select_NHANVIEN 	@MANV nvarchar(10) = null
as
begin
	set nocount on
	if @MANV is null or @MANV = ''
	select * from NHANVIEN
	else
	select * from NHANVIEN where MANV = @MANV
 
	insert into ACTIVITYLOG (ACTION, DESCRIPTION, USERNAME)
	values (	'select_nhanvien',
	   			case
    			   when @MANV is null or @MANV = '' then N'xem toàn bộ bảng NHANVIEN'
    			   else N'xem nhân viên có mã: ' + @MANV
	   			end,
	   			suser_sname()
       		)
end
---test
GO
declare @MANV nvarchar(10) = 'NV00000201'
exec dbo.select_NHANVIEN @MANV

--2a. Tạo stored procedure xử lý dữ liệu nhà cung cấp
go
create or alter procedure dbo.insert_NHACUNGCAP @TENNCC nvarchar(50),
												@DCHI nvarchar(80),
												@SDT varchar(10),
												@MANCC varchar(10) output
as
begin
	set nocount on
	--kiểm tra đầu vào
	if @TENNCC is null or @TENNCC = ''
	begin
        raiserror(N'Tên nhà cung cấp không được để trống', 16, 1)
    	return -1
	end

    set @MANCC = dbo.fMaNCC()
    ---ghi nhật ký hoạt động
	insert into activitylog (action, description, username)
	values ('insert_nhacungcap', N'thêm ncc mới: ' + @TENNCC, suser_sname())
 
	insert into NHACUNGCAP(MANCC, TENNCC, DCHI, SDT)
	values (@MANCC, @TENNCC, @DCHI, @SDT)
	return 0
end
---test
GO
declare @TENNCC nvarchar(50) = N'Xưởng vải A',
                 	 @DCHI nvarchar(80) = '23 Lê Khiết, Quảng Ngãi',
                 	 @SDT varchar(10) = '0789822018',
                 	 @MANCC varchar(10)                            	       	
exec dbo.insert_NHACUNGCAP  @TENNCC,
							@DCHI,
							@SDT,
							@MANCC out
print @MANCC
SELECT * FROM ACTIVITYLOG

--2b. Tạo stored procedure để trả về dữ liệu nhà cung cấp
go
create or alter procedure dbo.select_NHACUNGCAP @MANCC nvarchar(10) = null
as
begin
       	set nocount on
		--kiểm tra input
       	if @MANCC is null or @MANCC = ''
	   	begin
		select * from NHACUNGCAP
		end
       	else
		begin
	   	select * from NHACUNGCAP where MANCC = @MANCC
		end
		--ghi nhật ký
       	insert into ACTIVITYLOG (ACTION, DESCRIPTION, USERNAME)
       	values ('select_nhacungcap',
	   			case
    				when @MANCC is null or @MANCC = '' then N'xem toàn bộ bảng NHACUNGCAP'
    			else N'xem nhà cung cấp có mã: ' + @MANCC
	   			end,
	   			suser_sname()
       			)
end

---test
GO
declare @MANCC nvarchar(10) = 'NCC0000200'
exec dbo.select_NHACUNGCAP @MANCC

--3a. Tạo stored procedure xử lý dữ liệu hàng hóa
go
create or alter procedure dbo.insert_HANGHOA	@TENHH nvarchar(50),
												@SLTK float,
												@DG_BAN decimal(18,0),
												@MAHH varchar(10) output
as
begin
	set nocount on
	--kiểm tra đầu vào
	if @TENHH is null or @TENHH = ''
	begin
        raiserror(N'tên hàng hóa không được để trống', 16, 1)
    	return -1
	end
	
	set @MAHH = dbo.fMaHH()
    --ghi nhật ký hoạt động
	insert into activitylog (action, description, username)
	values ('insert_hanghoa', N'thêm hàng hóa mới: ' + @TENHH, suser_sname())
 
	insert into HANGHOA(MAHH, TENHH, SLTK, DG_BAN)
	values (@MAHH, @TENHH, @SLTK, @DG_BAN)
	return 0
end
 
---test
GO
declare @TENHH nvarchar(50) = 'vải đen',
                 	 @SLTK float = '200',
                 	 @DG_BAN decimal(18,0) = '678000',
                 	 @MAHH varchar(10)                                  	       	
exec dbo.insert_HANGHOA @TENHH,
						@SLTK,
                        @DG_BAN,
                        @MAHH out
print @MAHH

--3b. Tạo stored procedure để trả về dữ liệu hàng hóa
go
create procedure dbo.select_HANGHOA
       	@MAHH nvarchar(10) = null
as
begin
       	if @MAHH is null or @MAHH = ''
	   	select * from HANGHOA
       	else
	   	select * from HANGHOA where MAHH = @MAHH
 
       	insert into ACTIVITYLOG (ACTION, DESCRIPTION, USERNAME)
       	values (
				'select_hanghoa',
	   			case
    			   when @MAHH is null or @MAHH = '' then 'xem toàn bộ bảng HANGHOA'
    			   else 'xem hàng hóa có mã: ' + @MAHH
	   			end,
	   			suser_sname()
       			)
end

---test
GO
declare @MAHH nvarchar(10) = 'HH0000201'
exec dbo.select_HANGHOA @MAHH
 
--4a. Tạo stored procedure xử lý dữ liệu khách hàng
go
create or alter procedure dbo.insert_KHACHHANG @TENKH nvarchar(50),
                                               @DCHI nvarchar(80),
                                               @SDT varchar(10),
                                               @MAKH varchar(10) output
as
begin
	set nocount on
 
    --kiểm tra đầu vào
	if @TENKH is null or @TENKH = ''
	begin
    	raiserror('tên khách hàng không được để trống', 16, 1)
    	return -1
	end
 
    set @MAKH = dbo.fMaKH()
    --ghi nhật ký hoạt động
	insert into activitylog (action, description, username)
	values ('insert_khachhang', N'thêm khách hàng mới: ' + @tenkh, suser_sname())
 
	insert into KHACHHANG(MAKH, TENKH , DCHI, SDT)
	values (@MAKH, @TENKH , @DCHI, @SDT)
	return 0
end
 
--test
GO
declare @TENKH nvarchar(50) = N'Nguyễn Phi',
        @DCHI nvarchar(80) = 'Đà Nẵng',
        @SDT varchar(10) = '0789822019',
        @MAKH varchar(10)                          	       	
exec dbo.insert_KHACHHANG @TENKH,
                          @DCHI,
                          @SDT,
                          @MAKH out
select * from ACTIVITYLOG
SELECT * FROM KHACHHANG

--4b. Tạo stored procedure để trả về dữ liệu khách hàng
go
create or alter procedure dbo.select_KHACHHANG @MAKH nvarchar(10) = null
as
begin
       	if @MAKH is null or @MAKH = ''
	   	select * from KHACHHANG
       	else
	   	select * from KHACHHANG where MAKH = @MAKH
 
       	insert into ACTIVITYLOG (ACTION, DESCRIPTION, USERNAME)
       	values (
				'select_khachhang',
	   			case
    			   when @MAKH is null or @MAKH = '' then N'xem toàn bộ bảng KHACHHANG'
    			   else N'xem khách hàng có mã: ' + @MAKH
	   			end,
	   			suser_sname()
       			)
end
 
--test
GO
declare @MAKH nvarchar(10) = ''
exec dbo.select_KHACHHANG @MAKH
 
--5a. Tạo stored procedure xử lý dữ liệu hóa đơn nhập
go
create or alter procedure dbo.insert_HD_NHAP	@NGAYHDNHAP date,
												@NGAYNO date,
												@TONGTIENHANG decimal(18,0),
												@CK decimal(18,0),
												@TONGTHANHTOAN decimal(18,0),
												@MANV varchar(10),
												@MANCC varchar(10),
												@SOHDN varchar(10) output
as
begin
    set nocount on

    if @MANV is null or @MANV = '' or @MANCC is null or @MANCC = ''
    begin
        raiserror('Mã nhân viên hoặc mã nhà cung cấp không được để trống', 16, 1)
        return -1
    end

    
	declare @MaxSOHDN int
	select @MaxSOHDN = max(cast(substring(SOHDN, 4, 7) as int)) from HD_NHAP
	where isnumeric(substring(SOHDN, 4, 7)) = 1 and left(SOHDN, 3) = 'HDN'

	SET @MaxSOHDN = isnull(@MaxSOHDN, 0)

	SET @SOHDN = 'HDN' + right('0000000' + CAST(@MaxSOHDN + 1 as varchar(7)), 7)

    insert into ACTIVITYLOG(ACTION, DESCRIPTION, USERNAME)
    values ('INSERT_HD_NHAP', N'thêm hóa đơn nhập mới', suser_sname())

    insert into HD_NHAP(SOHDN, NGAYHDNHAP, NGAYNO, TONGTIENHANG, CK, TONGTHANHTOAN, MANV, MANCC)
    values (@SOHDN, @NGAYHDNHAP, @NGAYNO, @TONGTIENHANG, @CK, @TONGTHANHTOAN, @MANV, @MANCC)
    return 0
end


---test
GO
declare	 @NGAYHDNHAP date = '2024/08/10',
		 @NGAYNO date,
		 @TONGTIENHANG decimal(18,0),
		 @CK decimal(18,0),
		 @TONGTHANHTOAN decimal(18,0),
		 @MANV varchar(10) = 'NV00000002',
		 @MANCC varchar(10) = 'NCC0000002',
		 @SOHDN varchar(10) 	
exec dbo.insert_HD_NHAP @NGAYHDNHAP,
						@NGAYNO,
						@TONGTIENHANG,
						@CK,
						@TONGTHANHTOAN,
						@MANV,
						@MANCC,
						@SOHDN out 
SELECT * FROM ACTIVITYLOG
SELECT * FROM HD_NHAP 

--5b. Tạo stored procedure để trả về dữ liệu hóa đơn nhập
go
create or alter procedure dbo.select_HD_NHAP @SOHDN nvarchar(10) = null
as
begin
	if @SOHDN is null or @SOHDN = ''
    	select * from HD_NHAP
	else
    	select * from HD_NHAP where SOHDN = @SOHDN
 
	insert into ACTIVITYLOG (ACTION, DESCRIPTION, USERNAME)
	values (
			'select_hd_nhap',
    		case
        		when @SOHDN is null or @SOHDN = '' then 'xem toàn bộ bảng HD_NHAP'
        		else 'xem hóa đơn nhập có mã: ' + @SOHDN
    		end,
    		suser_sname()
			)
end
---test
GO
declare	 @SOHDN nvarchar(10) = 'HDN0000001'
exec dbo.select_HD_NHAP @SOHDN

--6a. Tạo stored procedure xử lý dữ liệu chi tiết nhập
go
create or alter procedure dbo.insert_CHITIET_NHAP
    @MAHH varchar(10),
    @SOHDN varchar(10),
    @DG_NHAP decimal(18,0),
    @SL_NHAP float,
    @THANHTIEN decimal(18,0)
as
begin
    set nocount on

    if @MAHH is null or @MAHH = '' or @SOHDN is null or @SOHDN = ''
    begin
        raiserror('Mã hàng hóa hoặc số hóa đơn không được để trống', 16, 1)
        return -1
    end

    insert into ACTIVITYLOG(ACTION, DESCRIPTION, USERNAME)
    values ('INSERT_CHITIET_NHAP', 'thêm chi tiết nhập', suser_sname())

    insert into CHITIET_NHAP(SOHDN,MAHH, DG_NHAP, SL_NHAP, THANHTIEN)
    values (@SOHDN, @MAHH, @DG_NHAP, @SL_NHAP, @THANHTIEN)

    return 0
end
---test
GO
declare	 @MAHH varchar(10) = 'HH0000202',
		 @SOHDN varchar(10) = 'HDN0000002',
		 @DG_NHAP decimal(18,0) = 3000,
		 @SL_NHAP float= 3000,
		 @THANHTIEN decimal(18,0)
exec dbo.insert_CHITIET_NHAP  @MAHH,
							  @SOHDN,
							  @DG_NHAP,
							  @SL_NHAP,
							  @THANHTIEN
SELECT * FROM CHITIET_NHAP where SOHDN='HDN0000002'

--6b. Tạo stored procedure để trả về dữ liệu chi tiết hóa đơn nhập
go	
create or alter procedure dbo.select_CHITIET_NHAP @SOHDN nvarchar(10) = null
as
begin
	if @SOHDN is null or @SOHDN = ''
    	select * from CHITIET_NHAP
	else
    	select * from CHITIET_NHAP where SOHDN = @SOHDN
 
	insert into ACTIVITYLOG (ACTION, DESCRIPTION, USERNAME)
	values (
			'select_chitiet_nhap',
    		case
        		when @SOHDN is null then 'xem toàn bộ bảng CHITIET_NHAP'
        		else 'xem chi tiết nhập theo mã HDN: ' + @SOHDN
    		end,
    		suser_sname()
			)
end
---TEST
GO
declare	 @SOHDN nvarchar(10) = 'HDN0000001'
exec dbo.select_CHITIET_NHAP @SOHDN

--7a. Tạo stored procedure xử lý dữ liệu hóa đơn bán
go
create or alter procedure dbo.insert_HD_BAN @NGAYHDB date,
											@TONGTIENHANG decimal(18,0),
											@CHIETKHAU decimal(18,0),
											@TONGTHANHTOAN decimal(18,0),
											@MAKH varchar(10),
											@MANV varchar(10),
											@SOHDB varchar(10) output
as
begin
    set nocount on

    if @MAKH is null or @MAKH = '' or @MANV is null or @MANV = ''
    begin
        raiserror('Mã khách hàng hoặc mã nhân viên không được để trống', 16, 1)
        return -1
    end
	declare @MaxSOHDB int
	select @MaxSOHDB = max(cast(substring(SOHDB, 4, 7) as int)) from HD_BAN
	where isnumeric(substring(SOHDB, 4, 7)) = 1 and left(SOHDB, 3) = 'HDB'
	set @MaxSOHDB = isnull(@MaxSOHDB, 0)
	set @SOHDB = 'HDB' + right('0000000' + cast(@MaxSOHDB + 1 as varchar(7)), 7)

    insert into ACTIVITYLOG(ACTION, DESCRIPTION, USERNAME)
    values ('INSERT_HD_BAN', 'thêm hóa đơn bán', suser_sname())

    insert into HD_BAN(SOHDB, NGAYHDB, TONGTIENHANG, CHIETKHAU, TONGTHANHTOAN, MAKH, MANV)
    values (@SOHDB, @NGAYHDB, @TONGTIENHANG, @CHIETKHAU, @TONGTHANHTOAN, @MAKH, @MANV)
    return 0
end

---TEST
GO
declare	@NGAYHDB date = '2024/10/10',
		@TONGTIENHANG decimal(18,0),
		@CHIETKHAU decimal(18,0),
		@TONGTHANHTOAN decimal(18,0),
		@MAKH varchar(10) = 'KH00000201',
		@MANV varchar(10) = 'NV00000201',
		@SOHDB varchar(10) 			
exec dbo.insert_HD_BAN		@NGAYHDB,
							@TONGTIENHANG,
							@CHIETKHAU,
							@TONGTHANHTOAN,
							@MAKH,
							@MANV,
							@SOHDB out
select top 1 * from HD_BAN order by SOHDB desc

--7b. Tạo stored procedure để trả về dữ liệu hóa đơn bán
go
create or alter procedure dbo.select_HD_BAN @SOHDB nvarchar(10) = null
as
begin
	if @SOHDB is null OR @SOHDB = ''
    	select * from HD_BAN
	else
    	select * from HD_BAN where SOHDB = @SOHDB
 
	insert into ACTIVITYLOG (ACTION, DESCRIPTION, USERNAME)
	values (
			'select_hd_ban',
    		case
        		when @SOHDB is null OR @SOHDB = '' then 'xem toàn bộ bảng HD_BAN'
        		else 'xem hóa đơn bán có mã: ' + @SOHDB
    		end,
    		suser_sname()
			)
end
---TEST
GO
declare	 @SOHDB nvarchar(10) = 'HDB0000001'
exec dbo.select_HD_BAN @SOHDB

--8a. Tạo stored procedure xử lý dữ liệu chi tiết bán
go
create or alter procedure dbo.insert_CHITIET_BAN	@SOHDB varchar(10),
													@MAHH varchar(10),
													@SL_BAN float,
													@THANHTIEN decimal(18,0)
as
begin
    set nocount on

    if @SOHDB is null or @SOHDB = '' or @MAHH is null or @MAHH = ''
    begin
        raiserror('Số hóa đơn hoặc mã hàng hóa không được để trống', 16, 1)
        return -1
    end

    insert into ACTIVITYLOG(ACTION, DESCRIPTION, USERNAME)
    values ('INSERT_CHITIET_BAN', 'thêm chi tiết bán', suser_sname())

    insert into CHITIET_BAN(SOHDB, MAHH, SL_BAN, THANHTIEN)
    values (@SOHDB, @MAHH, @SL_BAN, @THANHTIEN)

    return 0
end
---test
GO
declare	@SOHDB varchar(10) = 'HDB0000001',
		@MAHH varchar(10) = 'HH0000199',
		@SL_BAN float,
		@THANHTIEN decimal(18,0)
exec dbo.insert_CHITIET_BAN		@SOHDB,
								@MAHH,
								@SL_BAN,
								@THANHTIEN
SELECT * FROM CHITIET_BAN where sohdb='HDB0000001'

--8b. Tạo stored procedure để trả về dữ liệu chi tiết hóa đơn bán
go
create or alter procedure dbo.select_CHITIETBAN @SOHDB nvarchar(10) = null
as
begin
	if @SOHDB is null or @SOHDB = ''
    	select * from CHITIET_BAN
	else
    	select * from CHITIET_BAN where SOHDB = @SOHDB
 
	insert into ACTIVITYLOG (ACTION, DESCRIPTION, USERNAME)
	values (
			'select_CHITIETBAN',
    		case
        		when @SOHDB is null or @SOHDB = '' then 'xem toàn bộ bảng CHITIET_BAN'
        		else 'xem chi tiết bán theo mã HDB: ' + @SOHDB
    		end,
    		suser_sname()
			)
end
---TEST
GO
declare	 @SOHDB nvarchar(10) = 'HDB0000002'
exec dbo.select_CHITIETBAN @SOHDB

--9a. Tạo stored procedure xử lý dữ liệu sổ nợ
go
create or alter procedure dbo.insert_SONO	@MANCC varchar(10),
											@TONGTIENNO decimal(18, 0),
											@HANTHANHTOAN date,
											@MASN varchar(10) output
as
begin
    set nocount on
    if @MANCC is null or @MANCC = ''
    begin
        raiserror('Mã khách hàng không được để trống', 16, 1)
        return -1
    end
    DECLARE @MaxSN INT
    SELECT @MaxSN = MAX(CAST(SUBSTRING(MASN, 3, 8) AS INT)) 
    FROM SONO
    WHERE ISNUMERIC(SUBSTRING(MASN, 3, 8)) = 1 AND LEFT(MASN, 2) = 'SN'
    SET @MaxSN = ISNULL(@MaxSN, 0)
    SET @MASN = 'SN' + RIGHT('00000000' + CAST(@MaxSN + 1 AS VARCHAR(8)), 8)

    -- Ghi log hoạt động
    insert into activitylog (action, description, username)
    values ('insert_SONO', 'thêm sổ nợ cho MAKH: ' + @MANCC, suser_sname())

    -- Chèn dữ liệu vào bảng SONO
    insert into SONO (MASN, MANCC, TONGTIENNO)
    values (@MASN, @MANCC, @TONGTIENNO)
    return 0
end

---TEST
GO
declare	@MANCC varchar(10) = 'NCC0000200',
		@TONGTIENNO decimal(18, 0) = 1000000,
		@HANTHANHTOAN date = '2024-12-31',
		@MASN varchar(10) 
exec dbo.insert_SONO	@MANCC,
						@TONGTIENNO,
						@HANTHANHTOAN,
						@MASN out
PRINT @MASN


--9b. Tạo stored procedure để trả về dữ liệu sổ nợ
go
create or alter procedure dbo.select_SONO @MASN nvarchar(10) = null
as
begin
	if @MASN is null or @MASN = ''
    	select * from SONO
	else
    	select * from SONO where MASN = @MASN
 
	insert into ACTIVITYLOG (ACTION, DESCRIPTION, USERNAME)
	values (
    		'select_sono',
    		case
        		when @MASN is null or @MASN = '' then 'xem toàn bộ bảng SONO'
        		else 'xem sổ nợ có mã: ' + @MASN
    		end,
    		suser_sname()
			)
end
--test
GO
declare	 @MASN nvarchar(10) = 'SN00000001'
exec dbo.select_SONO @MASN

--10a. Tạo stored procedure xử lý dữ liệu chi tiết nợ
go
create or alter procedure dbo.insert_CHITIET_NO @MASN varchar(10),
												@SOHDN varchar(10),
												@SOTIENNO decimal(18, 0)
as
begin
    set nocount on

    if @MASN is null or @MASN = ''
    begin
        raiserror('Mã sổ nợ không được để trống', 16, 1)
        return -1
    end

    insert into activitylog (action, description, username)
    values ('insert_CHITIET_NO', 'thêm chi tiết nợ cho MASONO: ' + cast(@MASN as varchar), suser_sname())

    insert into CHITIET_NO (SOHDN, MASN, SOTIENNO)
    values (@SOHDN, @MASN, @SOTIENNO)
    return 0
end

---TEST
GO
declare	@MASN varchar(10) = 'SN00000001',
		@SOHDN varchar(10) = 'HDN0000002',
		@SOTIENNO decimal(18, 0)
		
exec dbo.insert_CHITIET_NO @MASN,
							@SOHDN,
							@SOTIENNO
SELECT * FROM CHITIET_NO where MASN = 'SN00000001' and SOHDN = 'HDN0000002'

--10b. Tạo stored procedure để trả về dữ liệu chi tiết nợ
go
create or alter procedure dbo.select_CHITIET_NO @MASN nvarchar(10) = null
as
begin
	if @MASN is null or @MASN = ''
    	select * from CHITIET_NO
	else
    	select * from CHITIET_NO where MASN = @MASN
 
	insert into ACTIVITYLOG (ACTION, DESCRIPTION, USERNAME)
	values (
			'select_chitiet_no',
    		case
        		when @MASN is null or @MASN = '' then 'xem toàn bộ bảng CHITIET_NO'
        		else 'xem chi tiết nợ theo mã SONO: ' + @MASN
    		end,
    		suser_sname()
			)
end
---TEST
GO
declare	 @MASN nvarchar(10) = 'SN00000001'
exec dbo.select_CHITIET_NO @MASN

--11a. Tạo stored procedure xử lý dữ liệu thanh toán nợ
go
create or alter procedure dbo.insert_THANHTOAN_NO	@MASN varchar(10),
													@NGAYTRA date,
													@SOTIENTRA decimal(18, 0),
													@MATT varchar(10) output
as
begin
    set nocount on
    if @MASN is null or @MASN = ''
    begin
        raiserror('Mã sổ nợ không được để trống', 16, 1)
        return -1
    end

    DECLARE @MaxTT INT
    SELECT @MaxTT = MAX(CAST(SUBSTRING(MATT, 3, 8) AS INT)) 
    FROM THANHTOAN_NO
    WHERE ISNUMERIC(SUBSTRING(MATT, 3, 8)) = 1 AND LEFT(MATT, 2) = 'TT'
    SET @MaxTT = ISNULL(@MaxTT, 0)
    SET @MATT = 'TT' + RIGHT('00000000' + CAST(@MaxTT + 1 AS VARCHAR(8)), 8)

    insert into activitylog (action, description, username)
    values ('insert_THANHTOAN_NO', 'thêm thanh toán nợ cho MASN: ' + cast(@MASN as varchar), suser_sname())

    insert into THANHTOAN_NO (MATT, MASN, NGAYTRA, SOTIENTRA)
    values (@MATT, @MASN, @NGAYTRA, @SOTIENTRA)
    return 0
end

---TEST
GO
declare	@MASN varchar(10) = 'SN00000001',
		@NGAYTRA date,
		@SOTIENTRA decimal(18, 0),
		@MATT varchar(10)
exec dbo.insert_THANHTOAN_NO @MASN,
							@NGAYTRA,
							@SOTIENTRA,
							@MATT out
select * from THANHTOAN_NO where MASN='SN00000001'

--11b. Tạo stored procedure để trả về dữ liệu chi thanh toán nợ
go
create or alter procedure dbo.select_THANHTOAN_NO @MATT nvarchar(10) = null
as
begin
	if @MATT is null or @MATT = ''
    	select * from THANHTOAN_NO
	else
    	select * from THANHTOAN_NO where MATT = @MATT
 
	insert into ACTIVITYLOG (ACTION, DESCRIPTION, USERNAME)
	values (
			'select_thanhtoan_no',
    		case
        		when @MATT is null or @MATT = '' then 'xem toàn bộ bảng THANHTOAN_NO'
        		else 'xem thanh toán nợ có mã: ' + @MATT
    		end,
    		suser_sname()
			)
end
--test
GO
declare	 @MATT nvarchar(10) = 'TT00000001'
exec dbo.select_THANHTOAN_NO @MATT

------------------PHÂN QUYỀN-------------------
-- Admin 
GRANT EXECUTE ON dbo.insert_NHANVIEN TO Admin_role;
GRANT EXECUTE ON dbo.insert_NHACUNGCAP TO Admin_role;
GRANT EXECUTE ON dbo.insert_HANGHOA TO Admin_role;
GRANT EXECUTE ON dbo.insert_KHACHHANG TO Admin_role;
GRANT EXECUTE ON dbo.insert_INSERT_HD_NHAP TO Admin_role;
GRANT EXECUTE ON dbo.insert_INSERT_CHITIET_NHAP TO Admin_role;
GRANT EXECUTE ON dbo.insert_INSERT_HD_BAN TO Admin_role;
GRANT EXECUTE ON dbo.insert_INSERT_CHITIET_BAN TO Admin_role;
GRANT EXECUTE ON dbo.insert_CHITIET_NO TO Admin_role;
GRANT EXECUTE ON dbo.insert_THANHTOAN_NO TO Admin_role;
GRANT EXECUTE ON dbo.select_NHANVIEN TO Admin_role;
GRANT EXECUTE ON dbo.select_NHACUNGCAP TO Admin_role;
GRANT EXECUTE ON dbo.select_HANGHOA TO Admin_role;
GRANT EXECUTE ON dbo.select_KHACHHANG TO Admin_role;
GRANT EXECUTE ON dbo.select_INSERT_HD_NHAP TO Admin_role;
GRANT EXECUTE ON dbo.select_INSERT_CHITIET_NHAP TO Admin_role;
GRANT EXECUTE ON dbo.select_INSERT_HD_BAN TO Admin_role;
GRANT EXECUTE ON dbo.select_INSERT_CHITIET_BAN TO Admin_role;
GRANT EXECUTE ON dbo.select_CHITIET_NO TO Admin_role;
GRANT EXECUTE ON dbo.select_THANHTOAN_NO TO Admin_role;

-- Quản lý 
GRANT EXECUTE ON dbo.insert_NHANVIEN TO QuanLy_role;
GRANT EXECUTE ON dbo.insert_NHACUNGCAP TO QuanLy_role;
GRANT EXECUTE ON dbo.insert_HANGHOA TO QuanLy_role;
GRANT EXECUTE ON dbo.insert_KHACHHANG TO QuanLy_role;
GRANT EXECUTE ON dbo.insert_INSERT_HD_NHAP TO QuanLy_role;
GRANT EXECUTE ON dbo.insert_INSERT_CHITIET_NHAP TO QuanLy_role;
GRANT EXECUTE ON dbo.insert_INSERT_HD_BAN TO QuanLy_role;
GRANT EXECUTE ON dbo.insert_INSERT_CHITIET_BAN TO QuanLy_role;
GRANT EXECUTE ON dbo.insert_SONO TO QuanLy_role;
GRANT EXECUTE ON dbo.insert_CHITIET_NO TO QuanLy_role;
GRANT EXECUTE ON dbo.insert_THANHTOAN_NO TO QuanLy_role;
GRANT EXECUTE ON dbo.select_NHANVIEN TO QuanLy_role;
GRANT EXECUTE ON dbo.select_NHACUNGCAP TO QuanLy_role;
GRANT EXECUTE ON dbo.select_HANGHOA TO QuanLy_role;
GRANT EXECUTE ON dbo.select_KHACHHANG TO QuanLy_role;
GRANT EXECUTE ON dbo.select_INSERT_HD_NHAP TO QuanLy_role;
GRANT EXECUTE ON dbo.select_INSERT_CHITIET_NHAP TO QuanLy_role;
GRANT EXECUTE ON dbo.select_INSERT_HD_BAN TO QuanLy_role;
GRANT EXECUTE ON dbo.select_INSERT_CHITIET_BAN TO QuanLy_role;
GRANT EXECUTE ON dbo.select_SONO TO QuanLy_role;
GRANT EXECUTE ON dbo.select_CHITIET_NO TO QuanLy_role;
GRANT EXECUTE ON dbo.select_THANHTOAN_NO TO QuanLy_role;

-- Nhân viên 
-- Nhân viên - cấp quyền EXECUTE
GRANT EXECUTE ON dbo.insert_NHACUNGCAP TO NhanVien_role;
GRANT EXECUTE ON dbo.insert_HANGHOA TO NhanVien_role;
GRANT EXECUTE ON dbo.insert_KHACHHANG TO NhanVien_role;
GRANT EXECUTE ON dbo.insert_INSERT_HD_NHAP TO NhanVien_role;
GRANT EXECUTE ON dbo.insert_INSERT_CHITIET_NHAP TO NhanVien_role;
GRANT EXECUTE ON dbo.insert_INSERT_HD_BAN TO NhanVien_role;
GRANT EXECUTE ON dbo.insert_INSERT_CHITIET_BAN TO NhanVien_role;
GRANT EXECUTE ON dbo.select_NHACUNGCAP TO NhanVien_role;
GRANT EXECUTE ON dbo.select_HANGHOA TO NhanVien_role;
GRANT EXECUTE ON dbo.select_KHACHHANG TO NhanVien_role;
GRANT EXECUTE ON dbo.select_INSERT_HD_NHAP TO NhanVien_role;
GRANT EXECUTE ON dbo.select_INSERT_CHITIET_NHAP TO NhanVien_role;
GRANT EXECUTE ON dbo.select_INSERT_HD_BAN TO NhanVien_role;
GRANT EXECUTE ON dbo.select_INSERT_CHITIET_BAN TO NhanVien_role;

-- Từ chối INSERT, UPDATE, DELETE vì không kiểm tra logic & không log
DENY INSERT, UPDATE, DELETE ON dbo.KHACHHANG TO NhanVien_role;
DENY INSERT, UPDATE, DELETE ON dbo.NHACUNGCAP TO NhanVien_role;
DENY INSERT, UPDATE, DELETE ON dbo.HANGHOA TO NhanVien_role;
DENY INSERT, UPDATE, DELETE ON dbo.HD_NHAP TO NhanVien_role;
DENY INSERT, UPDATE, DELETE ON dbo.CHITIET_NHAP TO NhanVien_role;
DENY INSERT, UPDATE, DELETE ON dbo.HD_BAN TO NhanVien_role;
DENY INSERT, UPDATE, DELETE ON dbo.CHITIET_BAN TO NhanVien_role;

-- Từ chối truy cập dữ liệu nhạy cảm
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.SONO TO NhanVien_role;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.CHITIET_NO TO NhanVien_role;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.THANHTOAN_NO TO NhanVien_role;

-- Từ chối thực thi các thủ tục liên quan đến nhân viên
DENY EXECUTE ON dbo.insert_NHANVIEN TO NhanVien_role;
DENY EXECUTE ON dbo.select_NHANVIEN TO NhanVien_role;
DENY INSERT, UPDATE, DELETE ON dbo.NHANVIEN TO NhanVien_role;
















