-- =====================================================================
-- Forwarder: đối tác VNEID và API VNEID_CONSENT_CALLBACK (VNeID báo khách đã đồng ý / từ chối chia sẻ thông tin,
-- luồng mở tài khoản qua VNeID: D:\code\ebank-system\docs\design\onboard-vneid.md). Chạy bằng root.
-- Chạy lại được: secret, URL được cập nhật theo giá trị mới.
--
-- TRƯỚC KHI CHẠY: thay <SECRET_VNEID> (MỘT chỗ duy nhất, trong câu INSERT đầu tiên) bằng giá trị VNEID trong
-- %USERPROFILE%\.ebank\forwarder-partner-secrets.yaml (do D:\code\vneid-mock\docs\setup-keycloak-clients.py ghi,
-- cùng giá trị vneid.callback.secret trong vneid-mock-secrets.yaml). Không commit file đã điền secret.
-- Quên thay <SECRET_VNEID>: VNEID được tạo ở trạng thái INACTIVE, callback bị từ chối.
-- =====================================================================

USE forwarder_db;

INSERT INTO forwarder_db.partner (partner_id, partner_name, secret_key, status, created_at, updated_at)
SELECT 'VNEID', 'VNeID - Định danh điện tử (giả lập)', s.secret, IF(s.secret LIKE '<%', 'INACTIVE', 'ACTIVE'), NOW(), NOW()
FROM (SELECT '<SECRET_VNEID>' AS secret) AS s
ON DUPLICATE KEY UPDATE secret_key = s.secret,
                        status     = IF(s.secret LIKE '<%', 'INACTIVE', 'ACTIVE'),
                        updated_at = NOW();

-- Gọi qua API Gateway (cổng 8081), route /onboard-fwd/** của gateway chuyển tới onboard-service
INSERT INTO forwarder_db.gateway_route_config (api_id, target_url, http_method, is_active)
VALUES ('VNEID_CONSENT_CALLBACK', 'http://localhost:8081/onboard-fwd/v1/vneid/consents/callback', 'POST', 1) AS new_route
ON DUPLICATE KEY UPDATE target_url = new_route.target_url, http_method = new_route.http_method, is_active = 1;

INSERT IGNORE INTO forwarder_db.partner_api_permission (partner_id, api_id, created_at)
VALUES ('VNEID', 'VNEID_CONSENT_CALLBACK', NOW());

-- Kiểm tra: VNEID phải là ACTIVE và secret_length = 64
SELECT partner_id, status, CHAR_LENGTH(secret_key) AS secret_length FROM forwarder_db.partner;
SELECT p.partner_id, p.api_id, r.target_url, r.http_method, r.is_active
  FROM forwarder_db.partner_api_permission p
  JOIN forwarder_db.gateway_route_config r ON r.api_id = p.api_id
 WHERE p.partner_id = 'VNEID';
