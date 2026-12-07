<?php
/**
 * Database Configuration File
 * Campus Event Management System
 *
 * OVERLAY (DevOps repo only — the source repo is never modified).
 * Identical to backend/config.php in the source repo, except the four
 * DB defines below read DB_HOST / DB_USER / DB_PASS / DB_NAME from the
 * environment, with the original XAMPP values as fallbacks. In Kubernetes
 * the backend Deployment sets those variables from the campus-db-secret
 * Secret and the db Service name. Locally, with no variables set, the
 * original XAMPP values (localhost / root / '' / campus_event_management)
 * still apply, so the app still runs on XAMPP unchanged.
 */

// Prevent direct access
defined('ACCESS_ALLOWED') or define('ACCESS_ALLOWED', true);

// Database Configuration
define('DB_HOST', getenv('DB_HOST') ?: 'localhost');
define('DB_USER', getenv('DB_USER') ?: 'root');
define('DB_PASS', getenv('DB_PASS') ?: '');
define('DB_NAME', getenv('DB_NAME') ?: 'campus_event_management');

// Create Database Connection
function getDBConnection() {
    static $conn = null;
    
    if ($conn === null) {
        try {
            $conn = new mysqli(DB_HOST, DB_USER, DB_PASS, DB_NAME);
            
            if ($conn->connect_error) {
                error_log("Database Connection Failed: " . $conn->connect_error);
                die("Database connection failed. Please try again later.");
            }
            
            $conn->set_charset("utf8mb4");
        } catch (Exception $e) {
            error_log("Database Connection Error: " . $e->getMessage());
            die("Database connection error. Please try again later.");
        }
    }
    
    return $conn;
}

// File Upload Configuration
define('UPLOAD_BASE_DIR', __DIR__ . '/uploads/');
define('MAX_FILE_SIZE', 5 * 1024 * 1024); // 5MB
define('ALLOWED_IMAGE_TYPES', ['image/jpeg', 'image/jpg', 'image/png', 'image/gif']);

// Upload Directories
define('UPLOAD_EVENTS_DIR', UPLOAD_BASE_DIR . 'events/');
define('UPLOAD_USERS_DIR', UPLOAD_BASE_DIR . 'users/');
define('UPLOAD_VERIFICATION_DIR', UPLOAD_BASE_DIR . 'verification/');

// Create upload directories if they don't exist
function createUploadDirectories() {
    $dirs = [
        UPLOAD_BASE_DIR,
        UPLOAD_EVENTS_DIR,
        UPLOAD_USERS_DIR,
        UPLOAD_VERIFICATION_DIR
    ];
    
    foreach ($dirs as $dir) {
        if (!is_dir($dir)) {
            mkdir($dir, 0755, true);
        }
    }
}

// Session Configuration
if (session_status() === PHP_SESSION_NONE) {
    session_start();
}

// Timezone Configuration
date_default_timezone_set('Asia/Karachi');

// Error Reporting (set to 0 in production)
error_reporting(E_ALL);
ini_set('display_errors', 1);

// Security Headers
header("X-Content-Type-Options: nosniff");
header("X-Frame-Options: SAMEORIGIN");
header("X-XSS-Protection: 1; mode=block");

// Application Settings
define('APP_NAME', 'Campus Event Management System');
define('APP_VERSION', '1.0.0');

// Slot Configuration
define('SLOTS_PER_DAY', 5);
define('WORKING_DAYS', ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday']);

$SLOT_TIMINGS = [
    1 => ['start' => '08:30:00', 'end' => '10:00:00'],
    2 => ['start' => '10:00:00', 'end' => '11:30:00'],
    3 => ['start' => '11:30:00', 'end' => '13:00:00'],
    4 => ['start' => '13:30:00', 'end' => '15:00:00'],
    5 => ['start' => '15:00:00', 'end' => '16:30:00']
];

// Initialize
createUploadDirectories();

// Helper Functions
function sanitizeInput($data) {
    $data = trim($data);
    $data = stripslashes($data);
    $data = htmlspecialchars($data, ENT_QUOTES, 'UTF-8');
    return $data;
}

function redirectTo($page) {
    header("Location: $page");
    exit();
}

function isLoggedIn() {
    return isset($_SESSION['user_id']) && isset($_SESSION['user_type']);
}

function requireLogin() {
    if (!isLoggedIn()) {
        redirectTo('login.php');
    }
}

function getUserType() {
    return $_SESSION['user_type'] ?? null;
}

function getUserId() {
    return $_SESSION['user_id'] ?? null;
}

function checkUserType($allowedTypes) {
    if (!is_array($allowedTypes)) {
        $allowedTypes = [$allowedTypes];
    }
    
    if (!in_array(getUserType(), $allowedTypes)) {
        redirectTo('index.php');
    }
}

function logActivity($userType, $userId, $action, $entityType = null, $entityId = null, $details = null) {
    $conn = getDBConnection();
    $ipAddress = $_SERVER['REMOTE_ADDR'] ?? null;
    
    $stmt = $conn->prepare("INSERT INTO activity_logs (user_type, user_id, action, entity_type, entity_id, details, ip_address) VALUES (?, ?, ?, ?, ?, ?, ?)");
    $stmt->bind_param("sisssss", $userType, $userId, $action, $entityType, $entityId, $details, $ipAddress);
    $stmt->execute();
    $stmt->close();
}

function createNotification($userType, $userId, $title, $message, $relatedEntityType = null, $relatedEntityId = null) {
    $conn = getDBConnection();
    
    $stmt = $conn->prepare("INSERT INTO notifications (user_type, user_id, title, message, related_entity_type, related_entity_id) VALUES (?, ?, ?, ?, ?, ?)");
    $stmt->bind_param("sisssi", $userType, $userId, $title, $message, $relatedEntityType, $relatedEntityId);
    $stmt->execute();
    $stmt->close();
}

function generateCSRFToken() {
    if (!isset($_SESSION['csrf_token'])) {
        $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
    }
    return $_SESSION['csrf_token'];
}

function verifyCSRFToken($token) {
    return isset($_SESSION['csrf_token']) && hash_equals($_SESSION['csrf_token'], $token);
}

function formatDate($date) {
    return date('d M Y', strtotime($date));
}

function formatTime($time) {
    return date('h:i A', strtotime($time));
}

function formatDateTime($datetime) {
    return date('d M Y, h:i A', strtotime($datetime));
}
?>
