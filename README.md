# ZX7981PD 5G Dashboard (`zx7981pd-dashboard`)

Giao diện quản trị 5G nhẹ, đẹp (mặc định chủ đề **Anime**) dành cho **ZX7981PD (Fibocom FM350-GL)** chạy OpenWrt / ImmortalWrt. Khi truy cập trực tiếp địa chỉ IP modem (`http://<IP-modem>/`) sẽ tự động chuyển hướng vào `/dashboard/` (LuCI vẫn truy cập bình thường tại `/cgi-bin/luci/`).

## Tính năng
- **Tổng quan**: Tốc độ tải xuống/tải lên thời gian thực, đo Ping ICMP chuẩn (chạy ngầm, bỏ gói wake-up), sóng 4G/5G CA (tự ẩn khi không đọc được sóng), IP Public/WAN, nhiệt độ, CPU/RAM.
- **Wi-Fi & Chặn thiết bị**: Gộp chung Wi-Fi 2.4G + 5G (1 nút lưu duy nhất) và danh sách chặn MAC (Kick Wi-Fi + Firewall).
- **SMS**: Đọc, gửi, xóa tin nhắn trực tiếp qua `sms_tool`.
- **AT & TTL + Đổi IMEI (QModem)**: Chỉnh TTL toàn modem (IPv4/IPv6), terminal lệnh AT+, và đổi IMEI chuẩn QModem (`AT+EGMREXT=1,7` cho FM350-GL / `AT+EGMR` / `AT+GTSN` / `AT+LCTSN`, có tạo IMEI Luhn ngẫu nhiên).
- **Ping Reboot (Watchdog)**: Dịch vụ nền `procd` tự động reboot modem (hoặc reset card 5G) nếu mất mạng liên tục quá 5 phút (có thời gian chờ 120s sau boot chống lặp reboot).

---

## Cách 1: Build thành Package vào ROM OpenWrt / ImmortalWrt (Khuyên dùng)

Kéo repo trực tiếp vào thư mục `package/` của mã nguồn OpenWrt/ImmortalWrt:

```bash
git clone https://github.com/CHIENNT97/Dashboad_ZX7981.git package/zx7981pd-dashboard
```

Sau đó chọn gói trong `.config` hoặc `make menuconfig`:
- Trong `make menuconfig`: `LuCI` → `3. Applications` → `[*] zx7981pd-dashboard`
- Hoặc thêm vào `.config` (trong GitHub Actions / script build):
  ```ini
  CONFIG_PACKAGE_zx7981pd-dashboard=y
  ```

Khi ROM boot lần đầu, `uci-defaults` sẽ tự cấp quyền thực thi và bật sẵn dịch vụ `dash-watchdog`.

---

## Cách 2: Chèn trực tiếp vào thư mục `files/` (Custom Overlay / ImageBuilder)

```bash
git clone https://github.com/CHIENNT97/Dashboad_ZX7981.git /tmp/zx7981pd-dashboard
cp -a /tmp/zx7981pd-dashboard/files/* ./files/
chmod +x ./files/www/cgi-bin/dashboard-api ./files/usr/bin/dash-watchdog.sh ./files/etc/init.d/dash-watchdog ./files/etc/uci-defaults/99-zx7981pd-dashboard
```

---

## Cách 3: Đẩy nhanh qua SSH lên modem đang chạy (Windows PowerShell)

```powershell
.\deploy.ps1 -HostIp 192.168.6.1
```
