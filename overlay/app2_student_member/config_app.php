<?php
/**
 * Application Configuration - Student & Member Panel
 * App 2 Configuration File
 *
 * OVERLAY (DevOps repo only — the source repo is never modified).
 * Same defines, requires and helpers as the source config_app.php, except:
 *  - getAppUrl()/getAppPath() return '/app2_student_member/...' (was
 *    '/campus_event_management/app2_student_member/...'), so the final URL
 *    is http://IP:8082/app2_student_member/
 *  - getAppUrl()/getAppPath() strip a leading '/campus_event_management/'
 *    prefix and a leading '/app2_student_member/' prefix, so call sites
 *    that pass a full path do not produce a doubled prefix, and return
 *    '/uploads/...' and '/backend/...' paths unchanged (nginx serves
 *    those at the root).
 */
if (!defined('ACCESS_ALLOWED')) {
    define('ACCESS_ALLOWED', true);
}

define('APP_ROOT', realpath(__DIR__) . DIRECTORY_SEPARATOR);
define('BACKEND_PATH', realpath(dirname(__DIR__) . '/backend') . DIRECTORY_SEPARATOR);

require_once BACKEND_PATH . 'config.php';
require_once BACKEND_PATH . 'auth_functions.php';
require_once BACKEND_PATH . 'event_functions.php';
require_once BACKEND_PATH . 'registration_functions.php';
require_once BACKEND_PATH . 'duty_winner_functions.php';
require_once BACKEND_PATH . 'member_president_functions.php';

if (!defined('APP_NAME')) {
    define('APP_NAME', 'Campus Events - Student & Member Panel');
}

if (!defined('APP_VERSION')) {
    define('APP_VERSION', '1.0.0');
}

if (!defined('APP_TYPE')) {
    define('APP_TYPE', 'student_member');
}

// Helper function (DEPRECATED - use absolute paths)
function getAppUrl($path = '') {
    return getAppPath($path);
}

function getAppPath($path = '') {
    $path = ltrim($path, '/');
    if ($path === '') {
        return '/app2_student_member/';
    }
    // Paths that are already root-served must not gain the app prefix:
    // stored upload paths ('uploads/...') and the AJAX endpoints ('backend/...').
    if ($path === '' || strpos($path, 'uploads/') === 0 || strpos($path, 'backend/') === 0) {
        return '/' . $path;
    }
    // Strip a full XAMPP-style prefix if a call site passed one.
    $path = preg_replace('#^campus_event_management/app2_student_member/#', '', $path);
    $path = preg_replace('#^campus_event_management/#', '', $path);
    $path = preg_replace('#^app2_student_member/#', '', $path);
    return '/app2_student_member/' . $path;
}
?>
