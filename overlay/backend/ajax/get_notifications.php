<?php
/**
 * AJAX Handler for Getting Notifications
 *
 * OVERLAY (DevOps repo only — the source repo is never modified).
 * The source file contains THREE concatenated handlers in one file
 * (get_notifications, mark_notification_read, get_unread_count) with no
 * exit() between them, so one request outputs three JSON documents and
 * fetch().json() fails. This overlay keeps ONLY the first handler,
 * byte-for-byte in behaviour, and exits after output. The other two
 * handlers already exist as their own files (mark_notification_read.php,
 * get_unread_count.php). The require is also changed to the __DIR__ form
 * used by those two files, so it works regardless of php-fpm's cwd.
 */
define('ACCESS_ALLOWED', true);
require_once __DIR__ . '/../config.php';

header('Content-Type: application/json');

if (!isLoggedIn()) {
    echo json_encode(['success' => false, 'error' => 'Unauthorized']);
    exit;
}

$user_type = getUserType();
$user_id = getUserId();
$limit = isset($_GET['limit']) ? (int)$_GET['limit'] : 10;

$conn = getDBConnection();

$stmt = $conn->prepare("
    SELECT * FROM notifications 
    WHERE user_type = ? AND user_id = ? 
    ORDER BY created_at DESC 
    LIMIT ?
");
$stmt->bind_param("sii", $user_type, $user_id, $limit);
$stmt->execute();
$result = $stmt->get_result();

$notifications = [];
while ($row = $result->fetch_assoc()) {
    $notifications[] = $row;
}

$stmt->close();

echo json_encode([
    'success' => true,
    'notifications' => $notifications
]);
exit;
?>
