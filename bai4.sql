USE RikkeiClinicDB ;
-- PHÂN TÍCH KỸ THUẬT

/*
Cần 2 trigger:
  1. BEFORE INSERT ON Appointments  -> kiểm tra khi thêm lịch mới
  2. BEFORE UPDATE ON Appointments  -> kiểm tra khi dời lịch cũ

Mệnh đề WHERE dùng trong cả 2 trigger:
  - doctor_id = NEW.doctor_id          : cùng bác sĩ
  - appointment_date = NEW.appointment_date : trùng giờ
  - status != 'Cancelled'              : bỏ qua ca đã hủy (ngoại lệ 1)
  - appointment_id != NEW.appointment_id   : bỏ qua chính nó khi UPDATE (ngoại lệ 2)
    (với INSERT không cần dòng này vì bản ghi chưa tồn tại)
*/

-- TRIỂN KHAI

DELIMITER //

CREATE TRIGGER CheckDoubleBookingInsert
BEFORE INSERT ON Appointments
FOR EACH ROW
BEGIN
    IF EXISTS (
        SELECT 1 FROM Appointments
        WHERE doctor_id = NEW.doctor_id
          AND appointment_date = NEW.appointment_date
          AND status != 'Cancelled'
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lỗi: Bác sĩ đã có lịch hẹn vào khung giờ này';
    END IF;
END //

CREATE TRIGGER CheckDoubleBookingUpdate
BEFORE UPDATE ON Appointments
FOR EACH ROW
BEGIN
    IF EXISTS (
        SELECT 1 FROM Appointments
        WHERE doctor_id = NEW.doctor_id
          AND appointment_date = NEW.appointment_date
          AND status != 'Cancelled'
          AND appointment_id != NEW.appointment_id
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lỗi: Bác sĩ đã có lịch hẹn vào khung giờ này';
    END IF;
END //

DELIMITER ;

-- =============================================
-- KIỂM THỬ
-- =============================================

-- Kịch bản 1: Giờ trống hoàn toàn -> Thành công
INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status)
VALUES (201, 3, 102, '2026-08-01 14:00:00', 'Pending');

-- Kịch bản 2: Trùng giờ với ca 'Pending' của doctor 102 -> Bị chặn
INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status)
VALUES (202, 1, 102, '2026-08-01 14:00:00', 'Pending');

-- Kịch bản 3: Trùng giờ với ca 'Cancelled' (appointment_id=106, doctor=101, 2026-05-02 10:00) -> Thành công
INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status)
VALUES (203, 2, 101, '2026-05-02 10:00:00', 'Pending');

-- Kịch bản 4: Đổi trạng thái chính nó từ Pending -> Completed -> Thành công
UPDATE Appointments
SET status = 'Completed'
WHERE appointment_id = 104;