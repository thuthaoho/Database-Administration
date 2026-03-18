CREATE DATABASE nhom6
GO
USE nhom6
GO
CREATE TABLE NHACUNGCAP 
(
    MANCC VARCHAR(10) CONSTRAINT PK_NCC PRIMARY KEY,
    TENNCC NVARCHAR(50) NOT NULL,
    DCHI NVARCHAR(80),
    SDT VARCHAR(10) CONSTRAINT UQ_NCC_SDT UNIQUE CONSTRAINT CHK_NCC_SDT_LEN CHECK(LEN(SDT) = 10)
)

CREATE TABLE HANGHOA 
(
    MAHH VARCHAR(10) CONSTRAINT PK_HH PRIMARY KEY,
    TENHH NVARCHAR(50) NOT NULL,
    SLTK FLOAT CONSTRAINT CHK_HH_SLTK CHECK(SLTK >= 0),
    DG_BAN DECIMAL CONSTRAINT CHK_HH_DG_BAN CHECK(DG_BAN >= 0)
)

CREATE TABLE NHANVIEN 
(
    MANV VARCHAR(10) CONSTRAINT PK_NV PRIMARY KEY,
    TENNV NVARCHAR(50) NOT NULL,
    DCHI NVARCHAR(80),
    SDT VARCHAR(10) CONSTRAINT UQ_NV_SDT UNIQUE CONSTRAINT CHK_NV_SDT_LEN CHECK(LEN(SDT) = 10)
)

CREATE TABLE KHACHHANG 
(
    MAKH VARCHAR(10) CONSTRAINT PK_KH PRIMARY KEY,
    TENKH NVARCHAR(50) NOT NULL,
    DCHI NVARCHAR(80),
    SDT VARCHAR(10) CONSTRAINT UQ_KH_SDT UNIQUE CONSTRAINT CHK_KH_SDT_LEN CHECK(LEN(SDT) = 10)
)

CREATE TABLE HD_NHAP 
(
    SOHDN VARCHAR(10) CONSTRAINT PK_HDNHAP PRIMARY KEY,
    NGAYHDNHAP DATE CONSTRAINT CHK_NGAYHDNHAP CHECK(NGAYHDNHAP <= GETDATE()),
	NGAYNO DATE CONSTRAINT CHK_NGAYNO CHECK(NGAYNO <= GETDATE()),
    TONGTIENHANG DECIMAL CONSTRAINT CHK_HDNHAP_TONGTIENHANG CHECK(TONGTIENHANG >= 0),
	CK DECIMAL CONSTRAINT CHK_HDNHAP_CK CHECK(CK >= 0),
    TONGTHANHTOAN DECIMAL CONSTRAINT CHK_HDNHAP_TONGTHANHTOAN CHECK(TONGTHANHTOAN >= 0),
    MANV VARCHAR(10) CONSTRAINT FK_HDNHAP_NV FOREIGN KEY REFERENCES NHANVIEN(MANV),
    MANCC VARCHAR(10) CONSTRAINT FK_HDNHAP_NCC FOREIGN KEY REFERENCES NHACUNGCAP(MANCC)
)

CREATE TABLE CHITIET_NHAP 
(
    MAHH VARCHAR(10) NOT NULL,
    SOHDN VARCHAR(10) NOT NULL,
    DG_NHAP DECIMAL CONSTRAINT CHK_CT_NHAP_DG CHECK(DG_NHAP >= 0),
    SL_NHAP FLOAT CONSTRAINT CHK_CT_NHAP_SL CHECK(SL_NHAP >= 0),
    THANHTIEN DECIMAL CONSTRAINT CHK_CT_NHAP_TT CHECK(THANHTIEN >= 0),
    CONSTRAINT PK_CT_NHAP PRIMARY KEY (MAHH, SOHDN),
    CONSTRAINT FK_CT_NHAP_HH FOREIGN KEY (MAHH) REFERENCES HANGHOA(MAHH),
    CONSTRAINT FK_CT_NHAP_HDNHAP FOREIGN KEY (SOHDN) REFERENCES HD_NHAP(SOHDN)
)

CREATE TABLE HD_BAN 
(
    SOHDB VARCHAR(10) CONSTRAINT PK_HDBAN PRIMARY KEY,
    NGAYHDB DATE CONSTRAINT CHK_NGAYHDBAN CHECK(NGAYHDB <= GETDATE()),
    TONGTIENHANG DECIMAL CONSTRAINT CHK_HDBAN_TONGTIENHANG CHECK(TONGTIENHANG >= 0),
    CHIETKHAU DECIMAL CONSTRAINT CHK_HDBAN_CK CHECK(CHIETKHAU >= 0),
    TONGTHANHTOAN DECIMAL CONSTRAINT CHK_HDBAN_TONGTHANHTOAN CHECK(TONGTHANHTOAN >= 0),
	MAKH VARCHAR(10) CONSTRAINT FK_HDBAN_KH FOREIGN KEY REFERENCES KHACHHANG(MAKH),
    MANV VARCHAR(10) CONSTRAINT FK_HDBAN_NV FOREIGN KEY REFERENCES NHANVIEN(MANV)
)

CREATE TABLE CHITIET_BAN 
(
    SOHDB VARCHAR(10) NOT NULL,
    MAHH VARCHAR(10) NOT NULL,
    SL_BAN FLOAT CONSTRAINT CHK_CT_BAN_SL CHECK(SL_BAN >= 0),
    THANHTIEN DECIMAL CONSTRAINT CHK_CT_BAN_TT CHECK(THANHTIEN > 0),
    CONSTRAINT PK_CT_BAN PRIMARY KEY (SOHDB, MAHH),
    CONSTRAINT FK_CT_BAN_HDBAN FOREIGN KEY (SOHDB) REFERENCES HD_BAN(SOHDB),
    CONSTRAINT FK_CT_BAN_HH FOREIGN KEY (MAHH) REFERENCES HANGHOA(MAHH)
)

CREATE TABLE SONO 
(
    MASN VARCHAR(10) CONSTRAINT PK_SONO PRIMARY KEY,
    MANCC VARCHAR(10) CONSTRAINT FK_SONO_NCC FOREIGN KEY REFERENCES NHACUNGCAP(MANCC),
    TONGTIENNO DECIMAL CONSTRAINT CHK_SONO_TONGTIENNO CHECK(TONGTIENNO >= 0),
    HANTHANHTOAN DATE
)
CREATE TABLE THANHTOAN_NO 
(
    MATT VARCHAR(10) CONSTRAINT PK_THANHTOANNO PRIMARY KEY,
    MASN VARCHAR(10) CONSTRAINT FK_THANHTOANNO FOREIGN KEY REFERENCES SONO(MASN),
    NGAYTRA DATE CONSTRAINT CHK_THANHTOANNO_NGAYTRA CHECK(NGAYTRA <= GETDATE()),
    SOTIENTRA DECIMAL CONSTRAINT CHK_THANHTOANNO_SOTIENTRA CHECK(SOTIENTRA >= 0),
)
CREATE TABLE CHITIET_NO 
(
    SOHDN VARCHAR(10) CONSTRAINT FK_CHITIETNO_HDNHAP FOREIGN KEY (SOHDN) REFERENCES HD_NHAP(SOHDN),
    MASN VARCHAR(10) CONSTRAINT FK_CHITIETNO_SONO FOREIGN KEY (MASN) REFERENCES SONO(MASN),
    SOTIENNO DECIMAL CONSTRAINT CHK_CHITIETNO_SOTIENNO CHECK (SOTIENNO >= 0),
    CONSTRAINT PK_CHITIETNO PRIMARY KEY (SOHDN, MASN)
)

-----------------------NHACUNGCAP------------------------------
-- Hàm sinh mã NCC
create or alter function fMaNCC()
returns char(10)
as
begin
    declare @MaNCC_moi varchar(10)
    select @MaNCC_moi = max(MANCC) from NHACUNGCAP
    if @MaNCC_moi is null
        set @MaNCC_moi = 'NCC0000001'
    else
        set @MaNCC_moi = 'NCC' + right('0000000' + cast((cast(right(@MaNCC_moi,7) as int) + 1) as varchar(7)), 7)
    return @MaNCC_moi
end
go
select dbo.fMaNCC()

-- Thủ tục thêm NCC
create or alter procedure spNHACUNGCAP
as
begin
    declare @LoaiNCC table (Loai nvarchar(50))
    insert into @LoaiNCC values (N'Xưởng'), (N'Công ty'), (N'Đại lý')

    declare @Ten table (Ten nvarchar(50))
    insert into @Ten values (N'Phùng Nhài'), (N'Trinh Lê'), (N'Vải rẻ miền Trung'), (N'Bảo Ngọc'), (N'Ngọc Đẹt'), (N'Thương Trân'), (N'Hoàng Quyên'), (N'Vải Quảng Châu'), (N'Vải xuất nhập khẩu Hồng Phát'), (N'Nam Việt')

    declare @SoNhaNCC table (SoNha nvarchar(50))
    insert into @SoNhaNCC values 
    (293), (789), (484), (992), (383), 
    (105), (567), (812), (234), (678), 
    (901), (456), (321), (753), (159)

	declare @DuongNCC table (Duong nvarchar(50))
    insert into @DuongNCC values (N'Lê Lợi'), (N'Nguyễn Văn Linh'), (N'Tôn Đức Thắng'), (N'Trần Hưng Đạo'), (N'Lý Thái Tổ'), (N'Trường Chinh'), (N'Pasteur'), (N'Phạm Văn Đồng'), (N'Điện Biên Phủ'), (N'Hoàng Diệu')

	declare @PhuongNCC table (Phuong nvarchar(50))
    insert into @PhuongNCC values (N'Quận 1'), (N'Hải Châu'), (N'Cầu Giấy'), (N'Ninh Kiều'), (N'Thanh Khê'), (N'Đống Đa'),
	(N'Quận 3'), (N'Từ Liêm'), (N'Bình Thạnh'), (N'Sơn Trà')

	declare @TinhNCC table (Tinh nvarchar(50))
    insert into @TinhNCC values (N'TP.HCM'), (N'Đà Nẵng'), (N'Hà Nội'), (N'Cần Thơ'), (N'Hải Phòng'), (N'Bình Dương'), (N'Khánh Hòa'), (N'Đồng Nai'), (N'Quảng Ninh'), (N'Bắc Ninh')

	declare @sodt table (sodt varchar(10))
	declare @dem_sdt int = 0
	while @dem_sdt<300
	begin
		declare @SDTNgauNhien varchar(10)
		set @SDTNgauNhien = (select top 1 value from (values ('09'), ('07'), ('03'), ('08'), ('05')) as DSDauSo(value) order by newid()) + right('00000000' + cast(abs(checksum(newid())) % 100000000 as varchar), 8)

	    if not exists (select 1 from @sodt where sodt = @SDTNgauNhien)
		begin
	        insert into @sodt values (@SDTNgauNhien)
			set @dem_sdt = @dem_sdt + 1
		end
	end

    declare @i int = 1
    while @i <= 200
    begin
        declare @MANCC varchar(10), @TENNCC nvarchar(500), @SDT varchar(10), @DCHI nvarchar(500)
        set @MANCC = dbo.fMaNCC()

        select top 1 @TENNCC = Loai + ' ' + TEN 
        from @LoaiNCC cross apply @Ten
        order by newid()

		select top 1 @DCHI = SoNha +' '+ Duong + ', ' + Phuong + ', '+ Tinh
		from @SoNhaNCC cross apply @DuongNCC cross apply @PhuongNCC cross apply @TinhNCC
		order by newid()

		select top 1 @SDT = sodt from @sodt order by newid()
		delete from @sodt where sodt = @SDT

        insert into NHACUNGCAP (MANCC, TENNCC, SDT, DCHI)
        values (@MANCC, @TENNCC, @SDT , @DCHI)

        set @i = @i + 1
    end
end
exec spNHACUNGCAP
select top 5* from NHACUNGCAP
select count(*) from NHACUNGCAP
----------------------------------NHANVIEN------------------------------------
-- sinh mã tự động
create or alter function fMaNV()
returns char(10)
as
begin
    declare @manv_moi varchar(10)
    select @manv_moi = max(MANV) from NHANVIEN
    if @manv_moi is null
        set @manv_moi = 'NV00000001'
    else
        set @manv_moi = 'NV' + right('00000000' + cast((cast(right(@manv_moi,8) as int) + 1) as varchar(8)), 8)
    return @manv_moi
end
go
select dbo.fMaNV()
-- thủ tục thêm nhân viên
create or alter procedure spNHANVIEN
as
begin
    declare @ho table (ho nvarchar(50))
    insert into @ho values (N'Huỳnh'), (N'Nguyễn'), (N'Lê'), (N'Trần'), (N'Lý'), (N'Bùi'), (N'Hứa'), (N'Cao'), (N'Lương'), (N'Hồ')

    declare @tenlot table (tenlot nvarchar(255))
    insert into @tenlot values (N'Thị'), (N'Văn'), (N'Thị Bảo'), (N'Văn Thiên'), (N'Bảo'), (N'Thanh'), (N'Thị Thanh'), (N'Văn Nhật'), (N'Nhật'), (N'Nam')

    declare @ten table (ten nvarchar(255))
    insert into @ten values (N'Minh'), (N'Trinh'), (N'Thảo'), (N'Linh'), (N'Vinh'), (N'Duyên'), (N'Thư'), (N'Nhi'), (N'My'), (N'Dương')


    declare @SoNha table (SoNha nvarchar(50))
    insert into @SoNha values 
    (293), (789), (484), (992), (383), 
    (105), (567), (812), (234), (678), 
    (901), (456), (321), (753), (159)

    declare @duong table (duong nvarchar(255))
    insert into @duong values(N'Nguyễn Trãi'), (N'Quang Trung'), (N'Hai Bà Trưng'), (N'Võ Văn Kiệt'), (N'Phan Chu Trinh'), (N'Cách Mạng Tháng Tám'), (N'Ngô Quyền'), (N'Đinh Tiên Hoàng'), (N'Hoàng Văn Thụ'), (N'Thống Nhất')


    declare @phuong table (phuong nvarchar(255))
    insert into @phuong values (N'Phước Mỹ'), (N'An Hải Đông'), (N'Hòa Cường Bắc'), (N'Hòa Cường Nam'), (N'Mỹ An'), (N'Thạch Thang'), (N'Tam Thuận'), (N'An Khê'), (N'Hòa Minh'), (N'Khuê Trung')

    declare @sodt table (sodt varchar(10))
	declare @dem_sdt int = 0
	while @dem_sdt<300
	begin
		declare @SDTNgauNhien varchar(10)
		set @SDTNgauNhien = (select top 1 value from (values ('09'), ('07'), ('03'), ('08'), ('05')) as DSDauSo(value) order by newid()) + right('00000000' + cast(abs(checksum(newid())) % 100000000 as varchar), 8)

	    if not exists (select 1 from @sodt where sodt = @SDTNgauNhien)
		begin
	        insert into @sodt values (@SDTNgauNhien)
			set @dem_sdt = @dem_sdt + 1
		end
	end

    declare @j int = 1
    while @j <= 200
    begin
        declare @manv varchar(10), @tennv nvarchar(255), @sdt varchar(10), @dchi nvarchar(500)
        set @manv = dbo.fmanv()

        select top 1 @tennv = ho + ' ' + tenlot + ' ' + ten 
        from @ho cross apply @tenlot cross apply @ten
        order by newid()

        select top 1 @dchi = cast(sonha as nvarchar) + ' ' + duong + ', ' + phuong + N', TP. Đà Nẵng'
        from @sonha cross apply @duong cross apply @phuong
        order by newid()

        select top 1 @sdt = sodt from @sodt order by newid()
        delete from @sodt where sodt = @sdt

        insert into NHANVIEN (MANV, TENNV, SDT, DCHI)
        values (@manv, @tennv, @sdt , @dchi)

        set @j = @j + 1
    end
end
go
--test
exec spNHANVIEN
select top 5* from NHANVIEN
select count(*) from NHANVIEN
-------------------------KHACHHANG------------------------------
--Sinh mã tự động:
create or alter function fMaKH()
returns char(10)
as
begin
	declare @MAKH_moi varchar(10)
	select @MAKH_moi = max(MAKH) from KHACHHANG
	if @MAKH_moi is null
	set @MAKH_moi = 'KH00000001'
	else
	begin
	set @MAKH_moi = 'KH' + right('00000000'+ cast((cast(right(@MAKH_moi,8) as int) + 1) as varchar(8)),8)
	end
	return @MAKH_moi
end
select dbo.fMaKH()
--Module tạo dữ liệu dump
create or alter proc spKHACHHANG
as
begin
	declare @ho table (HO nvarchar(50))
	insert into @ho values
	(N'Huỳnh'), (N'Nguyễn'), (N'Lê'), (N'Trần'), (N'Lý'), (N'Bùi'), (N'Hứa'), (N'Cao'), (N'Lương'), (N'Hồ')

	declare @tenLot table (TENLOT nvarchar(30))
	insert into @tenLot values
	(N'Thị'), (N'Văn'), (N'Thị Lan'), (N'Hữu'), (N'Cẩm'), (N'Văn Đức'),(N'Hồng'), (N'Phú'), (N'Thị Xuân'), (N'Văn Lộc')

	declare @ten table (TEN nvarchar(30))
	insert into @ten values
	(N'An'), (N'Hạnh'), (N'Tuấn'), (N'Hiếu'), (N'Phúc'), (N'Quân'), (N'Tài'), (N'Ngọc'), (N'Khoa'), (N'Tâm')

	declare @SoNha table (SoNha nvarchar(50))
    insert into @SoNha values 
    (293), (789), (484), (992), (383), 
    (105), (567), (812), (234), (678), 
    (901), (456), (321), (753), (159)

	declare @TenDuong table (DUONG nvarchar(100))
	insert into @TenDuong values
	(N'Lê Hồng Phong'), (N'Phạm Ngũ Lão'), (N'Trần Phú'), (N'Bạch Đằng'), (N'Lý Tự Trọng'), (N'Tô Hiến Thành'), (N'Nguyễn Hữu Thọ'), (N'Hàm Nghi'), (N'Nguyễn Khuyến'), (N'Hùng Vương')

	declare @Phuong table (PHUONG nvarchar(255))
	insert into @Phuong values
	(N'Bến Nghé'), (N'Bến Thành'), (N'Cầu Ông Lãnh'), (N'Cô Giang'), (N'Đa Kao'), (N'Phạm Ngũ Lão'), (N'Tân Định'), (N'Hiệp Bình Chánh'), (N'Linh Trung'), (N'An Phú')

	declare @TinhTP table (TINHTP nvarchar(255))
	insert into @TinhTP values
	(N'Thừa Thiên Huế'), (N'Bà Rịa - Vũng Tàu'), (N'Long An'), (N'Tây Ninh'), (N'Lâm Đồng'), (N'Nghệ An'), (N'Thanh Hóa'), (N'Quảng Nam'), (N'Bình Định'), (N'Cà Mau')

	declare @sodt table (sodt varchar(10))
	declare @dem_sdt int = 0
	while @dem_sdt<300
	begin
		declare @SDTNgauNhien varchar(10)
		set @SDTNgauNhien = (select top 1 value from (values ('09'), ('07'), ('03'), ('08'), ('05')) as DSDauSo(value) order by newid()) + right('00000000' + cast(abs(checksum(newid())) % 100000000 as varchar), 8)

	    if not exists (select 1 from @sodt where sodt = @SDTNgauNhien)
		begin
	        insert into @sodt values (@SDTNgauNhien)
			set @dem_sdt = @dem_sdt + 1
		end
	end

    declare @j int = 1
    while @j <= 200
    begin
        declare @maKH varchar(10), @tenKH nvarchar(255), @sdt varchar(10), @dchi nvarchar(500)
        set @maKH = dbo.fMaKH()

        select top 1 @tenKH = ho + ' ' + tenlot + ' ' + ten 
        from @ho cross apply @tenlot cross apply @ten
        order by newid()

        select top 1 @dchi = cast(sonha as nvarchar) + ' ' + duong + ', ' + phuong + N', TP. Đà Nẵng'
        from @sonha cross apply @TenDuong cross apply @phuong
        order by newid()

        select top 1 @sdt = sodt from @sodt order by newid()
        delete from @sodt where sodt = @sdt

        insert into KHACHHANG(MAKH, TENKH, SDT, DCHI)
        values (@maKH, @tenkh, @sdt , @dchi)

        set @j = @j + 1
    end
end


--test
exec spKHACHHANG
select top 5* from KHACHHANG
select count (*) from KHACHHANG
------------------------HANGHOA--------------------------
-- hàm sinh mã tự động 
create or alter function fMaHH()
returns char(10)
as
begin
    declare @MAHH_moi varchar(10)
    select @MAHH_moi = max(MAHH) from HANGHOA
    if @MAHH_moi is null
        set @MAHH_moi = 'HH00000001'
    else
        set @MAHH_moi = 'HH' + right('00000000' + cast((cast(right(@MAHH_moi,8) as int) + 1) as varchar(8)), 8)
    return @MAHH_moi
end
go
select dbo.fMaHH()
-- tạo dữ liệu dump 
create or alter procedure spHANGHOA
as
begin
    declare @LoaiVai table (Loai nvarchar(50))
    insert into @LoaiVai values (N'Linen'), (N'Boi'), (N'Lụa'), (N'Lanh')

    declare @HoaTiet table (HoaTiet nvarchar(50))
    insert into @HoaTiet values (N'Thêu'), (N'Họa tiết xe'), (N'Hoa'), (N'Trơn')

    declare @Mau table (Mau nvarchar(50))
    insert into @Mau values (N'Xanh'), (N'Đỏ'), (N'Vàng'), (N'Tím')

    declare @i int = 1
    while @i <= 200
    begin
        declare @MAHH varchar(10), @TENHH nvarchar(255)
        set @MAHH = dbo.fMaHH()

        select top 1 @TENHH = Loai + ' ' + HoaTiet + ' ' + Mau
        from @LoaiVai cross apply @HoaTiet cross apply @Mau
        order by newid()

        insert into HANGHOA (MAHH, TENHH, SLTK, DG_BAN)
        values (@MAHH, @TENHH, 0, null)

        set @i = @i + 1
    end
end
go

--test
exec spHANGHOA
select top 5* from HANGHOA
select count(*) from HANGHOA
-----------------------HD_BAN------------------------
-- hàm sinh mã tự động  
go
create or alter function fSoHDB(@i int)
returns varchar(10)
as
begin
	declare @SoHDB varchar(10)
	set @SoHDB='HDB' + right('0000000' + cast(@i as varchar(7)), 7)
	return @SoHDB
end
go
-- tạo dữ liệu dump 
create or alter procedure spHD_BAN
as
begin
    declare @i int = 1
    while @i <= 1000000
    begin
        declare @SOHDB varchar(10), @NGAYHDB date, @CHIETKHAU DECIMAL(2,1), @MAKH varchar(10), @MANV varchar(10)
        set @SOHDB = dbo.fSOHDB(@i)
        
        -- sinh ngày ngẫu nhiên từ 2020 đến hiện tại
        set @NGAYHDB = dateadd(day, -abs(checksum(newid()) % datediff(day, '2020-01-01', getdate())), getdate())
        
        -- chiết khấu ngẫu nhiên từ {0.0, 0.1, 0.2, ..., 1.0}
        declare @CK table (CK decimal(2,1))
		insert into @CK values 
		(0.0), (0.1), (0.2), (0.3), (0.4), 
		(0.5), (0.6), (0.7), (0.8), (0.9)
        
        -- lấy ngẫu nhiên mã nhân viên và mã khách hàng
        select top 1 @MANV = MANV from NHANVIEN order by newid()
        select top 1 @MAKH = MAKH from KHACHHANG order by newid()
		select top 1 @CHIETKHAU = CK from @CK order by newid()

        insert into HD_BAN (SOHDB, NGAYHDB, TONGTIENHANG, CHIETKHAU, TONGTHANHTOAN, MANV, MAKH)
        values (@SOHDB, @NGAYHDB, null, @CHIETKHAU, null, @MANV, @MAKH)
        
        set @i = @i + 1
    end
end
go


--TEST
exec spHD_BAN
select top 5* from HD_BAN
select count(*) from HD_BAN
delete from HD_BAN
---chạy lệnh để thay đổi kiểu dữ liệu của database
alter table HD_BAN alter column CK decimal(2,1)

-----------------------CHITIET_BAN---------------------------
create or alter procedure spCHITIET_BAN
as
begin
    declare @i int = 1
    while @i <= 1000000
    begin
        declare @SoHDB varchar(10), @MAHH varchar(10), @SL_BAN float, @DG_BAN decimal(18,2), @THANHTIEN decimal(18,2)

        set @SoHDB = dbo.fSoHDB(@i)
        select top 1 @MAHH = MAHH from HANGHOA order by newid()

        -- số lượng bán: ngẫu nhiên 10, 20, 30, ...
        declare @SL table (SL nvarchar(50))
		insert into @SL values 
		(10), (20), (30), (40), (50), (60)
		select top 1 @SL_BAN = SL from @SL order by newid()
        
        -- lấy đơn giá bán từ bảng HANGHOA
        select @DG_BAN = DG_BAN from HANGHOA where MAHH = @MAHH
        
        -- tính thành tiền
        set @THANHTIEN = @SL_BAN * @DG_BAN
        
        insert into CHITIET_BAN (SOHDB, MAHH, SL_BAN, THANHTIEN)
        values (@SOHDB, @MAHH, @SL_BAN, @THANHTIEN)
        
        set @i = @i + 1
    end
end
go
--TEST
exec spCHITIET_BAN
select top 5* from CHITIET_BAN
select count(*) from CHITIET_BAN
delete from CHITIET_BAN
------------------------HD_NHAP--------------------------
-- Sinh mã tự động
go
create or alter function fSoHDN(@i int)
returns varchar(10)
as
begin
	declare @SoHDN varchar(10)
	set @SoHDN='HDN' + right('0000000' + cast(@i as varchar(7)), 7)
	return @SoHDN
end
go
select dbo.fSoHDN(23)
go

-- Module tạo dữ liệu dump
create or alter proc spHD_NHAP
as
begin
	declare @i int = 1
	while @i <= 1000000

	begin
		declare @SOHDN varchar(10), @NGAYHDNHAP date, @NGAYNO date, @TONGTIENHANG decimal, @CK decimal(2,1), @TONGTHANHTOAN decimal, @MANCC varchar(10), @MANV varchar(10)

		set @SOHDN =dbo.fSoHDN(@i)
		-- Sinh ngày hóa đơn nhập từ năm 2020 đến hiện tại
		set @NGAYHDNHAP = dateadd(day, -abs(checksum(newid()) % datediff(day, '2020-01-01', getdate())), getdate())

		set @NGAYNO = @NGAYHDNHAP

		-- chiết khấu ngẫu nhiên từ {0.0, 0.1, 0.2, ...}
        declare @ChietKhau table (ChietKhau decimal(2,1))
		insert into @ChietKhau values 
		(0.0), (0.1), (0.2), (0.3), (0.4), 
		(0.5), (0.6), (0.7), (0.8), (0.9)
		select top 1 @CK = CHIETKHAU from @ChietKhau order by newid()
		select top 1 @MANV = MANV from NHANVIEN order by newid()
		select top 1 @MANCC = MANCC from NHACUNGCAP order by newid()

		insert into HD_NHAP (SOHDN, NGAYHDNHAP, NGAYNO, TONGTIENHANG, CK, TONGTHANHTOAN, MANV, MANCC)
        values (@SOHDN, @NGAYHDNHAP, @NGAYNO, NULL, @CK, NULL, @MANV, @MANCC)

		set @i = @i + 1
	end
end

--TEST
exec spHD_NHAP
select top 5* from HD_NHAP 
select count(*) from HD_NHAP

--------------------------CHITIET_NHAP-----------------------------
GO
create or alter proc spCHITIET_NHAP
as
begin
	declare @i int = 1
	while @i <= 1000000

	begin
		declare @MAHH varchar(10),
				@SOHDN varchar(10),
				@DG_NHAP decimal,
				@SL_NHAP float,
				@THANHTIEN decimal

		select top 1 @MAHH = MAHH from HANGHOA order by newid()

		set @SOHDN =dbo.fSoHDN(@i)

		set @DG_NHAP = cast((1000000 + (rand() * 8000000)) as decimal)

         -- số lượng nhập: ngẫu nhiên 100, 200, 300, ...
        declare @SL table (SL nvarchar(50))
		insert into @SL values 
		(100), (200), (300), (400), (500), (600)
		select top 1 @SL_NHAP = SL from @SL order by newid()
		set @THANHTIEN = @DG_NHAP * @SL_NHAP

		insert into CHITIET_NHAP (MAHH, SOHDN, DG_NHAP, SL_NHAP, THANHTIEN)
        values (@MAHH, @SOHDN, @DG_NHAP, @SL_NHAP, @THANHTIEN)
        set @i = @i + 1
	end
end

--TEST
exec spCHITIET_NHAP
select top 5* from CHITIET_NHAP order by sohdn asc
select count(*) from CHITIET_NHAP
-------------------------SONO-----------------------------
--sinh mã tự động
go
create or alter function fMaSN(@i int)
returns varchar(10)
as
begin
	declare @MaSN varchar(10)
	set @MaSN='SN' + right('00000000' + cast(@i as varchar(8)), 8)
	return @MaSN
end
go
--test
select dbo.fMaSN(23)
go

--module tạo dữ liệu dump
go
create or alter proc spSONO
as 
begin
    declare @i int = 1
    while @i <= 1000000
    begin
        declare @MaSN varchar(10), @MaNCC varchar(10), @Tongtienno decimal, @Hanthanhtoan date

        set @MaSN = dbo.fMaSN(@i)

        select top 1 @MaNCC = MANCC from NHACUNGCAP order by newid()

        insert into SONO(MASN, MANCC, TONGTIENNO, HANTHANHTOAN)
        values (@MaSN, @MANCC, null, null)

        set @i = @i + 1
    end
end
go



--test
exec spSONO
select top 5* from SONO
select count(*) from SONO
-----------------------CHITIET_NO------------------------
go
create or alter proc spCHITIET_NO
as
begin
    declare @i int = 1  
    while @i <= 1000000  
    begin  
		declare @SOHDN varchar(10), @MASN varchar(10), @SOTIENNO decimal

		set @SOHDN = dbo.fSoHDN(@i)

		set @MASN = dbo.fMaSN(@i)

        select @SOTIENNO = TONGTHANHTOAN
		from HD_NHAP
		where @SOHDN=SOHDN

        insert into CHITIET_NO (SOHDN, MASN, SOTIENNO)  
        values (@SOHDN, @MASN, @SOTIENNO)  

        set @i = @i + 1  
    end  
end
--test
exec spCHITIET_NO
select top 5* from CHITIET_NO
select count(*) from CHITIET_NO

-------------------------THANHTOAN_NO-----------------------------
--sinh mã tự động
go
create or alter function fMaTT(@i int)
returns varchar(10)
as
begin
	declare @MaTT varchar(10)
	set @MaTT='TT' + right('00000000' + cast(@i as varchar(8)), 8)
	return @MaTT
end
go
--test
select dbo.fMaTT(24)

--module tạo dữ liệu dump
go
create or alter proc spTHANHTOAN_NO
as 
begin
    declare @i int = 1
    while @i <= 1000000
    begin
        declare @MaTT varchar(10), @MaSN varchar(10), @NgayTra date, @Sotientra decimal

        set @MaTT = dbo.fMaTT(@i)

		set @MASN = dbo.fMaSN(@i)

        select
		-- Ngày trả trong phạm vi 30 ngày kể từ ngày nợ
        @NgayTra = dateadd(day, abs(checksum(newid()) % 30), hd.NGAYNO),
		-- số tiền trả <= tổng tiền nợ từ bảng SONO
        @Sotientra = floor(rand() * (s.TONGTIENNO + 1)) 
		from SONO s join CHITIET_NO ct on ct.MASN=s.MASN
		join HD_NHAP hd on ct.SOHDN = hd.SOHDN
        where s.TongTienNo > 0

		insert into THANHTOAN_NO(MATT, MASN, NGAYTRA, SOTIENTRA)
		values( @MaTT, @MaSN, @NgayTra, @Sotientra)
		
        set @i = @i + 1
    end
end
go
--test
exec spTHANHTOAN_NO
select top 5* from THANHTOAN_NO
select count(*) from THANHTOAN_NO
--------------P2: XÂY DỰNG ÍT NHẤT 10 MODULE PHỤC VỤ R5---------------
--module 1: update TONGTIENHANG và TONGTHANHTOAN của HD_NHAP khi có CHITIET_NHAP mới insert
create or alter trigger tg_TONGTIEN_HD_NHAP
on CHITIET_NHAP
for insert
as
begin
	declare @SOHDN varchar(10)
	select @SOHDN=SOHDN from inserted

	update HD_NHAP
	set TONGTIENHANG=(select sum(THANHTIEN) from CHITIET_NHAP where SOHDN=@SOHDN),
		TONGTHANHTOAN =	(select sum(THANHTIEN) from CHITIET_NHAP where SOHDN=@SOHDN)
						*(1-(select CK from HD_NHAP where SOHDN=@SOHDN))
	where SOHDN=@SOHDN
end
drop trigger tg_TONGTIEN_HD_NHAP

--module 2:update DG_BAN của HANGHOA khi có CHITIET_NHAP mới insert
--DG_BAN=DG_NHAP*1,3
create or alter trigger tgGiaBan
on CHITIET_NHAP
for insert
as
begin
	update HANGHOA
	set DG_BAN = i.DG_NHAP * 1.3
	from HANGHOA h join inserted i on h.MAHH=i.MAHH
end	
drop trigger tgGiaBan

--module 3: update TONGTIENNO và HANTHANHTOAN của SONO khi có CHITIET_NO mới insert
--HANTHANHTOAN=NGAYNO+30
--TONGTIENNO=SUM(SOTIENNO)-SUM(SOTIENTRA)
create or alter trigger tg_HANTHANHTOAN_TONGTIENNO
on CHITIET_NO
for insert
as
begin
	update SONO
	set HANTHANHTOAN =	dateadd(day, 30, n.NGAYNO) 
						from SONO s 
						join inserted i on s.MASN = i.MASN
						join HD_NHAP n on n.SOHDN = i.SOHDN

	update SONO
	set TONGTIENNO = (
		select ISNULL(sum(SOTIENNO), 0) - ISNULL(sum(SOTIENTRA), 0)
		from CHITIET_NO n 
		left join THANHTOAN_NO t on n.MASN = t.MASN
		where n.MASN = sn.MASN
	)
	from SONO sn
	join inserted i on sn.MASN = i.MASN

end
drop trigger tg_HANTHANHTOAN_TONGTIENNO

--module 4: update TONGTIENNO của SONO khi có THANHTOAN_NO mới insert
--TONGTIENNO=SUM(SOTIENNO)-SUM(SOTIENTRA)
create or alter trigger Tg_TONGTIENNO_SONO
on THANHTOAN_NO
for insert, update
as
begin
    update SONO
    set TONGTIENNO = 
        case 
            when n6.TotalNo - ISNULL(n6.TotalTra, 0) < 0 then 0
            else n6.TotalNo - ISNULL(n6.TotalTra, 0)
        end
    from SONO s
    join (select s.MASN, 
         (select SUM(SOTIENNO) from CHITIET_NO where MASN = s.MASN) as TotalNo,
         (select SUM(SOTIENTRA) from THANHTOAN_NO where MASN = s.MASN) as TotalTra
        from SONO s
        join inserted i on s.MASN = i.MASN
    ) as n6
    on s.MASN = n6.MASN
end
drop trigger Tg_TONGTIENNO_SONO

--module 5: update TONGTIENHANG và TONGTHANHTOAN của HD_BAN khi có CHITIET_BAN mới insert
go
create or alter trigger tg_TONGTIEN_HD_BAN
on CHITIET_BAN
for insert
as
begin
	declare @SOHDB varchar(10)
	select @SOHDB=SOHDB from inserted

	update HD_BAN
	set TONGTIENHANG = (select sum(THANHTIEN) from CHITIET_BAN where SOHDB=@SOHDB),
TONGTHANHTOAN = (select sum(THANHTIEN) from CHITIET_BAN where SOHDB=@SOHDB) *        (1 - (select CHIETKHAU from HD_BAN where SOHDB=@SOHDB))
	where SOHDB=@SOHDB
end
drop trigger tg_TONGTIEN_HD_BAN

--module 6: Cập nhật SLTK khi có phiếu nhập hàng (CHITIET_NHAP)
go
create or alter trigger tg_capnhat_sltk_nhap  
on chitiet_nhap  
for insert  
as  
begin  
    update hanghoa  
    set sltk = hanghoa.sltk + i.sl_nhap  
    from hanghoa  
    join inserted i on hanghoa.mahh = i.mahh  
end  
drop trigger tg_capnhat_sltk_nhap  

--module 7: Cập nhật SLTK khi có hóa đơn bán hàng (CHITIET_BAN)
go
create or alter trigger tg_capnhat_sltk_ban  
on chitiet_ban  
for insert  
as  
begin  
    update hanghoa  
    set sltk = hanghoa.sltk - inserted.sl_ban  
    from hanghoa  
    join inserted on hanghoa.mahh = inserted.mahh  
end  
drop trigger tg_capnhat_sltk_ban  

--Module 8: Trigger kiểm tra SL_BAN <= SLTK (CTHD_BAN)
go
create or alter trigger Tg_KIEMTRA_SLTK
on CHITIET_BAN
for insert
as
begin
     if exists (
        select 1  
        from inserted i  
        join HANGHOA hh on i.MAHH = hh.MAHH  
        where i.SL_BAN > hh.SLTK
    )  
    begin
        print N'Lỗi: Số lượng bán lớn hơn số lượng tồn kho'
        rollback
    end
end
drop trigger Tg_KIEMTRA_SLTK

--Module 9: Trigger kiểm tra SOTIENTRA(THANHTOAN_NO) không vượt quá TONGTIENNO(SONO) 
go
create or alter trigger tg_KIEMTRA_SOTIENTRA
on THANHTOAN_NO
after insert, update
as
begin
	if exists (select 1 from inserted i join SONO s on i.MASN = s.MASN
					where i.SOTIENTRA > s.TONGTIENNO)
	begin
		print N' Lỗi: Số tiền trả không vượt quá tổng tiền nợ'
		rollback
	end
end
drop trigger tg_KIEMTRA_SOTIENTRA

--Module 10: Tạo Stored Procedure để tính tổng doanh thu trong khoảng thời gian tuỳ chọn
go
create or alter proc sp_TinhTongDoanhThuBan @Ngaybatdau date, 
											@Ngayketthuc date, 
											@Tongtien decimal output
as
begin
	if @Ngaybatdau > @Ngayketthuc
	begin
		print N' Ngày bắt đầu phải nhỏ hơn hoặc bằng ngày kết thúc'
		return
	end
	select @Tongtien = sum(TONGTHANHTOAN) 
	from HD_BAN
	where NGAYHDB between @NgayBatDau and @NgayKetThuc
	print N'Tổng doanh thu từ ngày ' + cast(@ngaybatdau as varchar) + N' đến ngày ' + cast(@ngayketthuc as varchar) + ': '  + CAST(@TongTien AS VARCHAR) + 'VND'
end
--test
go
declare @kq decimal
EXEC sp_TinhTongDoanhThuBan 
    @NgayBatDau = '2024-01-01',
    @NgayKetThuc = '2025-01-01',
	@tongtien = @kq
--Module 11: Tạo Stored Procedure để tính tổng chi phí nhập hàng trong khoảng thời gian tuỳ chọn
go
create or alter proc sp_TinhTongChiPhiNhap	@Ngaybatdau date, 
											@Ngayketthuc date, 
											@Tongtien decimal output
as
begin
	if @Ngaybatdau > @Ngayketthuc
	begin
		print N' Ngày bắt đầu phải nhỏ hơn hoặc bằng ngày kết thúc'
		return
	end
	select @Tongtien = sum(TONGTHANHTOAN) 
	from HD_NHAP
	where NGAYHDNHAP between @NgayBatDau and @NgayKetThuc
	print N'Tổng chi phí nhập hàng từ ngày ' + cast(@ngaybatdau as varchar) + N' đến ngày ' + cast(@ngayketthuc as varchar) + ': '  + CAST(@TongTien AS VARCHAR) + 'VND'
end
--test
go
declare @kq decimal
EXEC sp_TinhTongChiPhiNhap
    @NgayBatDau = '2024-01-01',
    @NgayKetThuc = '2025-01-01',
	@tongtien = @kq

--Module 12: Thêm mới 1 hoá đơn nhập Sp_Insert_HD_Nhap nếu biết ngày nhập, chiết khấu, mã nhà cung cấp, mã nhân viên 
--TRINH
go
create or alter proc sp_Insert_HD_Nhap	@Ngaynhap date, 
										@Chietkhau decimal(2,1), 
										@MaNCC varchar(10), 
										@MaNV varchar(10), 
										@kq bit output
as
begin
	set transaction isolation level repeatable read
	begin transaction
		-- thêm Ngày nợ = ngày nhập
		declare @Ngayno date
		set @Ngayno = @Ngaynhap
		--Kiểm tra ngày nhập có hợp lệ hay không? Nếu không, ngừng xử lý
		if @Ngaynhap > getdate()
		begin
			print N'Ngày nhập không hợp lệ'
			set @kq =0
			rollback transaction
			return
		end

		--Kiểm tra chiết khẩu có hợp lệ hay không
		if @Chietkhau <0 or @chietkhau >= 1
		begin
			print N'Chiết khấu không hợp lệ'
			set @kq=0
			rollback transaction
			return
		end
	
		--Kiểm tra mã nhà cung cấp có tồn tại hay không? Nếu không, ngừng xử lý
		if not exists (select 1 from NHACUNGCAP where MANCC = @MaNCC)
		begin
			print N'Mã nhà cung cấp không tồn tại'
			set @kq=0
			rollback transaction
			return
		end

		--Kiểm tra mã nhân viên có tồn tại hay không? Nếu không, ngừng xử lý
		if not exists (select 1 from NHANVIEN where MANV = @MaNV)
		begin
			print N'Mã nhân viên không tồn tại'
			set @kq =0
			rollback transaction
			return
		end

		--Tính SoHDN mới dựa trên hàm fSoHDN()
		declare @SoHDNmoi varchar(10)
		select @SoHDNmoi = dbo.fSoHDN(max(cast(right(SOHDN,7) as int))+1) 
		from HD_NHAP

		--Thêm bản ghi mới vào HD_NHAP
		insert into HD_NHAP( SOHDN, NGAYHDNHAP, NGAYNO, CK, MANCC, MANV)
		values ( @SoHDNmoi, @Ngaynhap, @Ngayno, @Chietkhau, @MaNCC, @MaNV)
		if @@ROWCOUNT <=0
		begin
			print N'Insert thất bại'
			set @kq=0
			rollback transaction
			return
		end
		else
		begin
			print N'Insert thành công'
			set @kq=1
			commit transaction
		end
end
--test
go
declare @Ngaynhap date='2023-12-24', 
		@Chietkhau decimal(2,1)=0.5, 
		@MaNCC varchar(10)='NCC0000001', 
		@MaNV varchar(10)='NV00000001', 
		@kq bit
exec sp_Insert_HD_Nhap	@Ngaynhap,
						@Chietkhau, 
						@MaNCC, 
						@MaNV, 
						@kq output
print @kq

--Module 13: Thêm mới 1 chi tiết hoá đơn nhập sp_Insert_CT_Nhap nếu biết số hoá đơn nhập, mã hàng hoá, đơn giá nhập, số lượng nhập
--MINH
go
create or alter proc sp_Insert_CT_Nhap	@SOHDN varchar(10),
					 					@MAHH varchar(10),
										@DG_NHAP decimal(18,0),
										@SL_NHAP float,
										@kq bit out
as
begin
	set transaction isolation level repeatable read
	begin transaction
		---1. Kiểm tra số hoá đơn nhập có tồn tại hay không? Nếu không, ngừng xử lý
		if not exists (select 1 from HD_NHAP where @SOHDN = SOHDN)
		begin
			print N'Hoá đơn không tồn tại'
			set @kq = 0
			rollback transaction
			return
		end

		---2. Kiểm tra mã hàng hoá có tồn tại hay không? Nếu không, ngừng xử lý
		if not exists (select 1 from HANGHOA where @MAHH = MAHH)
		begin
			print N'Hàng hoá không tồn lại'
			set @kq = 0
			rollback transaction 
			return
		end

		---3. Kiểm tra đơn giá nhập có hợp lệ hay không? Nếu không, ngừng xử lý
		if @DG_NHAP < 0
		begin
			print 'Don gia nhap khong hop le'
			set @kq = 0
			rollback transaction 
			return
		end

		---4. Kiểm tra số lượng nhập có hợp lệ hay không? Nếu không, ngừng xử lý
		if @SL_NHAP is null or @SL_NHAP <= 0
		begin
			print 'Chiet khau khong hop le'
			set @kq = 0
			rollback transaction 
			return
		end

		---5. Thêm bản ghi mới vào CHITIET_NHAP 
		declare @THANHTIEN decimal(18,0)
		set @THANHTIEN = @DG_NHAP * @SL_NHAP

		insert into CHITIET_NHAP (MAHH, SOHDN, DG_NHAP, SL_NHAP, THANHTIEN)
		values (@MAHH, @SOHDN, @DG_NHAP, @SL_NHAP, @THANHTIEN)
		if @@ROWCOUNT <= 0
		begin
			print N'Thêm mới thất bại'
			set @kq = 0
			rollback transaction
			return
		end
		else
		begin
			print N'Thực hiện thành công tất cả các bước'
			set @kq = 1
			commit transaction
		end
end
--test
declare @SOHDN varchar(10) = 'HDN1000001',
		@MAHH varchar(10) = 'HH0000001',
		@DG_NHAP decimal(18,0) = '300',
		@SL_NHAP float = '500',
		@kq bit
exec sp_Insert_CT_Nhap @SOHDN,
					  	@MAHH,
					  	@DG_NHAP,
					  	@SL_NHAP,
						@kq out
print @kq

--Module 14: Thêm mới 1 hoá đơn bán Sp_Insert_HD_Ban nếu biết ngày bán, chiết khấu, mã khách hàng, mã nhân viên 
--vinh
go
create or alter procedure sp_insert_HD_BAN  @NGAYHDB date,
											@CHIETKHAU float,
											@MAKH varchar(10),
											@MaNV varchar(10),
											@kq bit out
as
begin
	set transaction isolation level repeatable read
	begin transaction
		--1.Kiểm tra ngày bán có hợp lệ hay không? Nếu không, ngừng xử lý
		if @NGAYHDB> getdate()
		begin
			print 'Ngay ban khong hop le'
			set @kq=0
			rollback transaction
			return
		end
		--2.Kiểm tra chiết khấu có hợp lệ hay không (ChietKhau>=0 và ChietKhau<1)? Nếu không, ngừng xử lý
		if @CHIETKHAU < 0 or @CHIETKHAU >= 1
		begin
			print 'Chiet khau khong hop le '
			set @kq=0
			rollback transaction
			return
		end
		--3.Kiểm tra mã khách hàng có tồn tại hay không? Nếu không, ngừng xử lý
		if not exists (select 1 from KHACHHANG where @MAKH=MAKH)
		begin
			print 'MAKH khong ton tai'
			set @kq=0
			rollback transaction
			return
		end
		--4.Kiểm tra mã nhân viên có tồn tại hay không? Nếu không, ngừng xử lý
		if not exists (select 1 from NHANVIEN where @MaNV=MANV)
		begin
			print 'MANV khong ton tai'
			set @kq=0
			rollback transaction
			return
		end
		--5.Tính SoHDB mới dựa trên hàm fSoHDB
		declare @SoHDBmoi varchar(10)
		select @SoHDBmoi = dbo.fSoHDB(max(cast(right(SOHDB,7) as int))+1) 
		from HD_BAN

		--6.Thêm bản ghi mới vào HD_BAN
		insert into HD_BAN( SOHDB, NGAYHDB, CHIETKHAU, MAKH, MANV)
		values ( @SoHDBmoi, @NGAYHDB, @Chietkhau, @MaKH, @MaNV)
		if @@ROWCOUNT <=0
		begin
			print N'Insert thất bại'
			set @kq=0
			rollback transaction
			return
		end
		else
		begin
			print N'Insert thành công'
			set @kq=1
			commit transaction
		end
end
--TEST
GO
declare @NGAYHDB date='2025-01-01',
		@CHIETKHAU float=0.5,
		@MAKH varchar(10)='KH00000001',
		@MaNV varchar(10)='NV00000001',
		@kq bit 
exec sp_insert_HD_BAN	@ngayhdb, 
						@chietkhau, 
						@makh, 
						@manv, 
						@kq out
--Module 15: Thêm mới 1 chi tiết hoá đơn bán sp_Insert_CT_Ban nếu biết số hoá đơn bán, mã hàng hoá, số lượng bán
--linh
go
create or alter proc Sp_Insert_CT_Ban	@SOHDB varchar(10),
										@MAHH varchar(10),
										@SL_BAN float,
										@kq bit out
as
begin
	set transaction isolation level repeatable read
	begin transaction
		-- Kiểm tra số hóa đơn bán có tồn tại không
		if not exists (select 1 from HD_BAN where SOHDB = @SOHDB)
		begin
			print N'Số hóa đơn bán không tồn tại'
			set @kq = 0
			rollback transaction
			return
		end

		--Kiểm tra mã hàng hoá có tồn tại hay không? Nếu không, ngừng xử lý
		--Nếu có, tìm ra đơn giá bán của hàng hoá đó
		if not exists (select 1 from HANGHOA where MAHH = @MAHH)
		begin
			print N'Mã hàng hoá không tồn tại'
			set @kq = 0
			rollback transaction
			return
		end
		
		declare @DG_BAN decimal(18,2), @SLTK float
		select @DG_BAN = DG_BAN, @SLTK=SLTK from HANGHOA where MAHH = @MAHH
		
		--Kiểm tra số lượng bán có hợp lệ hay không? Nếu không, ngừng xử lý
		if @SL_BAN < 0 or @SL_BAN > @SLTK
		begin
			print N'Số lượng bán không hợp lệ'
			set @kq = 0
			rollback transaction
			return
		end
		--tính thành tiền
		declare @ThanhTien decimal = @DG_BAN * @SL_BAN

		--Thêm bản ghi mới vào CHITIET_BAN 
		insert into CHITIET_BAN (SOHDB, MAHH, SL_BAN, THANHTIEN)
		values (@SOHDB, @MAHH, @SL_BAN, @ThanhTien)
		if @@ROWCOUNT <= 0
		begin
			print N'Thêm mới thất bại'
			set @kq = 0
			rollback transaction
			return
		end
		else
		begin
			print N'Thực hiện thành công tất cả các bước'
			set @kq = 1
		end

		--Kiểm tra sau khi thêm mới CHITIET_BAN nếu số lượng tồn kho nhỏ hơn 5 (if  sltk < 5) 
		--thì đưa ra cảnh báo ‘Mặt hàng [Tên hàng hoá] sắp hết hàng’
		declare @TENHH nvarchar(50)
		select @SLTK = SLTK, @TENHH = TENHH from HANGHOA where MAHH = @MAHH
		if @SLTK < 5
		begin
			print N'Mặt hàng ' + @TENHH + N' sắp hết hàng'
		end
	commit transaction
end
--test
go
declare @SOHDB varchar(10) = 'HDB1000001' ,
		@MAHH varchar(10) = 'HH0000001',
		@SL_BAN float = 3299,
		@kq bit
exec Sp_Insert_CT_Ban @SOHDB,
					  	@MAHH,
					  	@SL_BAN,
					  	@kq out
print @kq
--Module 16:Thống kê tổng số hóa đơn bán của một nhân viên cụ thể
Module 16: Viết thủ tục thống kê tổng số hóa đơn bán của một nhân viên cụ thể 	

Tên proc	sp_Tong_HoaDon_NhanVien
Mục đích	Thống kê tổng số hóa đơn bán của một nhân viên cụ thể để hỗ trợ quản lý và đánh giá hiệu suất làm việc
Input	MANV  @MANV
Output	Tổng số hóa đơn bán của nhân viên đó  @tongHD
Process	1. Lấy @tongHD bằng count(SOHDB) của bảng HD_BAN, điều kiện: @MANV = MANV
2. In ra màn hình kết quả @tongHD


--Module 16: Thống kê tổng số hóa đơn bán của một nhân viên cụ thể
go
create or alter proc sp_Tong_HoaDon_NhanVien(@MANV varchar(10))
as
begin	
	if not exists (select 1 from NHANVIEN where @MANV=MANV)
	begin
		print N'MANV không tồn tại'
		return
	end

	declare @tongHD int 
	select @tongHD = (select count(SOHDB) from HD_BAN where @MANV = MANV)
	print N'Tổng số hóa đơn của nhân viên có mã nhân viên' +' '+ cast(@MANV as varchar) +' ' + N'là' + ' ' + cast(@tongHD as varchar)
end
---test
---trường hợp 1: kết quả không tìm thấy nhân viên
declare @MANV varchar(10) = 'NV00000201'
exec sp_Tong_HoaDon_NhanVien @MANV

---trường hợp 2: sau khi đã thêm SOHDB thì kết quả ra = 18
declare @MANV varchar(10) = 'NV00000200'
exec sp_Tong_HoaDon_NhanVien @MANV

--Module 17: Thống kê doanh thu theo ngày
go
CREATE OR ALTER PROCEDURE sp_ThongKe_DoanhThuNgay
    @TuNgay DATE,
    @DenNgay DATE,
    @DoanhThu DECIMAL(18, 2) OUTPUT
AS
BEGIN
    IF @TuNgay > @DenNgay
    BEGIN
        PRINT N'Từ ngày không được lớn hơn đến ngày'
        RETURN
    END

    SELECT @DoanhThu = SUM(TONGTHANHTOAN)
    FROM HD_BAN
    WHERE NGAYHDB >= @TuNgay AND NGAYHDB <= @DenNgay

    IF @DoanhThu IS NULL
    BEGIN
        SET @DoanhThu = 0
    END

    PRINT N'Doanh thu từ ngày ' + CAST(@TuNgay AS VARCHAR) + ' đến ngày ' + CAST(@DenNgay AS VARCHAR) + ' là: ' + CAST(@DoanhThu AS VARCHAR)
END

--Test
GO
declare @Ngay date = '2025-12-09',
		@DoanhThu decimal
exec sp_ThongKe_DoanhThuNgay @Ngay, @DoanhThu out

--Module 18: Mặt hàng bán chạy nhất trong khoảng thời gian cụ thể
go
create or alter proc sp_MatHang_BanChay_Nhat	@Ngaybatdau date, 
												@Ngayketthuc date
as
begin
	if @Ngaybatdau > @Ngayketthuc
	begin
		print N'Ngày bắt đầu phải nhỏ hơn hoặc bằng ngày kết thúc'
		return
	end
	select hh.MAHH,  
    hh.TENHH,  
    SUM(ct.SL_BAN) N'Số lượng'
	from CHITIET_BAN ct
	join HD_BAN hd on hd.SOHDB = ct.SOHDB
	join HANGHOA hh on hh.MAHH = ct.MAHH
	where hd.NGAYHDB between @Ngaybatdau and @Ngayketthuc
	group by hh.MAHH, hh.TENHH
	having sum(ct.SL_BAN) >= all (	select sum(ct2.SL_BAN)
									from CHITIET_BAN ct2 
									join HD_BAN hd2 on ct2.SOHDB = hd2.SOHDB
									where hd2.NGAYHDB between @Ngaybatdau and @Ngayketthuc
									group by ct2.MAHH )
end
--test
go
declare @Ngaybatdau date='2023-01-01', @Ngayketthuc date= '2023-09-01'
exec sp_MatHang_BanChay_Nhat @Ngaybatdau, @Ngayketthuc

--Module 19: So sánh doanh thu 12 tháng
go
create or alter proc sp_DoanhThu_12Thang @nam int
as
begin
	select month(NGAYHDB) N'Tháng', sum(TONGTHANHTOAN) N'Doanh thu'
	from HD_BAN
	where year(NGAYHDB)=@nam
	group by month(NGAYHDB)
	order by N'Doanh thu' desc
end
--test
declare @nam int=2023
exec sp_DoanhThu_12Thang @nam 

--Module 20: Top 5 khách hàng mua hàng nhiều nhất trong khoảng thời gian nhất định
go
create or alter proc sp_Top5_KhachHang_MuaNhieu @NgayBatDau date,
												@NgayKetThuc date
as
begin
	-- Kiểm tra ngày bắt đầu và kết thúc
	if @NgayBatDau > @NgayKetThuc
	begin
		print N'Ngày bắt đầu phải nhỏ hơn hoặc bằng ngày kết thúc'
		return
	end

	select top 5 with ties kh.MAKH, kh.TENKH, sum(hdb.TONGTHANHTOAN) as DoanhThu
	from KHACHHANG kh join HD_BAN hdb on kh.MAKH = hdb.MAKH
	where hdb.NGAYHDB between @NgayBatDau and @NgayKetThuc
	group by kh.MAKH, kh.TENKH
	order by DoanhThu desc
end
--test
go
declare @Ngaybatdau date='2023-01-01', @Ngayketthuc date= '2023-09-01'
exec sp_Top5_KhachHang_MuaNhieu @ngaybatdau, @ngayketthuc

--R5: 
--Tạo bảng TAIKHOAN

CREATE TABLE TaiKhoan (
	TenDN nvarchar(50) primary key,
	MatKhau nvarchar(50),
	HoTen nvarchar(100),
	Quyen bit
);

INSERT INTO TaiKhoan (TenDN, MatKhau, HoTen, Quyen)
VALUES (N'Bình An', N'1', N'admin', 1);
