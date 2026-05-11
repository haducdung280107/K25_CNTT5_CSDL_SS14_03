/*
Xác định dữ liệu đầu vào và đầu ra: 
+)Tham số đầu vào (IN):
p_patient_id (INT): Mã bệnh nhân.
p_medicine_id (INT): Mã thuốc.
p_quantity (INT): Số lượng cấp phát.
+)Tham số đầu ra (OUT):
p_status_message (VARCHAR): Chuỗi thông báo trạng thái trả về cho giao diện người dùng.

Đưa ra giải pháp:
+)Khai báo Handler: Để bắt lỗi và tự động ROLLBACK khi có sự cố hệ thống.
+)Kiểm tra tồn kho: Trước khi trừ kho, phải so sánh p_quantity với số lượng hiện có. Nếu không đủ, chủ động tung lỗi (SIGNAL) để hủy giao dịch.
+)Cập nhật kho: Trừ số lượng thuốc.
+)Cập nhật công nợ: Tính toán tiền (số lượng * đơn giá) và cộng vào bảng công nợ bệnh nhân.
+)Xác nhận: Nếu tất cả thành công, thực hiện COMMIT.


*/
DELIMITER //

CREATE PROCEDURE DispenseMedicine(
    IN p_patient_id INT, 
    IN p_medicine_id INT, 
    IN p_quantity INT,
    OUT p_status_message VARCHAR(255)
)
BEGIN
    DECLARE v_current_stock INT;
    DECLARE v_price DECIMAL(18,2);
    
    -- 1. Khai báo xử lý lỗi hệ thống
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_message = 'Lỗi: Hệ thống gặp sự cố, giao dịch đã được hủy!';
    END;
    START TRANSACTION;
    -- 2. Lấy số lượng tồn và đơn giá hiện tại
    SELECT stock_quantity, price INTO v_current_stock, v_price 
    FROM Medicines WHERE medicine_id = p_medicine_id;
    -- 3. Kiểm tra điều kiện tồn kho
    IF v_current_stock < p_quantity THEN
        SET p_status_message = 'Lỗi: Số lượng tồn kho không đủ';
        ROLLBACK;
    ELSE
        -- 4. Trừ kho
        UPDATE Medicines 
        SET stock_quantity = stock_quantity - p_quantity 
        WHERE medicine_id = p_medicine_id;
        -- 5. Cộng dồn công nợ (Số lượng * Đơn giá)
        UPDATE Patient_Debts 
        SET total_debt = total_debt + (p_quantity * v_price) 
        WHERE patient_id = p_patient_id;
        -- 6. Hoàn tất thành công
        COMMIT;
        SET p_status_message = 'Đã cấp phát thành công';
    END IF;
END //
DELIMITER ;

CALL DispenseMedicine(101, 501, 2, @message);
SELECT @message; 

CALL DispenseMedicine(101, 501, 1000, @message);
SELECT @message; 

