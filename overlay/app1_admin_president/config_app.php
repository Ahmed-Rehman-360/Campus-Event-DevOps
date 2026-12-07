<?php
/**
 * Application Configuration - Admin & President Panel
 * App 1 Configuration File
 *
 * OVERLAY (DevOps repo only — the source repo is never modified).
 * Same defines, requires and helpers as the source config_app.php, except:
 *  - APP_BASE is '/app1_admin_president' (was '/campus_event_management/
 *    app1_admin_president'), so the final URL is http://IP:8082/app1_admin_president/
 *  - getAppUrl()/getAppPath() strip a leading '/campus_event_management/'
 *    prefix and a leading '/app1_admin_president/' prefix, so the many
 *    call sites that pass a full '/campus_event_management/...' path do not
 *    produce a doubled prefix, and return '/uploads/...' and
 *    '/backend/...' paths unchanged (nginx serves those at the root).
 * The large commented-out block at the top of the source file is dropped;
 * it was dead code and is not needed.
 */

if (!defined('ACCESS_ALLOWED')) {
    define('ACCESS_ALLOWED', true);
}

// Define base path constant
define('APP_BASE', '/app1_admin_president');

// Define paths
define('BACKEND_PATH', __DIR__ . '/../backend/');
define('APP_ROOT', __DIR__ . '/');

// Include shared backend functions
require_once BACKEND_PATH . 'config.php';
require_once BACKEND_PATH . 'auth_functions.php';
require_once BACKEND_PATH . 'event_functions.php';
require_once BACKEND_PATH . 'registration_functions.php';
require_once BACKEND_PATH . 'duty_winner_functions.php';
require_once BACKEND_PATH . 'member_president_functions.php';

// App-specific settings
if (!defined('APP_NAME')) define('APP_NAME', 'Campus Events - Admin & President Panel');
if (!defined('APP_VERSION')) define('APP_VERSION', '1.0.0');
if (!defined('APP_TYPE')) define('APP_TYPE', 'admin_president');

// Helper function for creating URLs (DEPRECATED - use direct paths)
function getAppUrl($path = '') {
    return getAppPath($path);
}

// Helper function for paths (DEPRECATED - use direct paths)
function getAppPath($path = '') {
    $path = ltrim($path, '/');
    if ($path === '') {
        return APP_BASE . '/';
    }
    // Paths that are already root-served must not gain the app prefix:
    // stored upload paths ('uploads/...') and the AJAX endpoints ('backend/...').
    if ($path === '' || strpos($path, 'uploads/') === 0 || strpos($path, 'backend/') === 0) {
        return '/' . $path;
    }
    // Strip a full XAMPP-style prefix if a call site passed one.
    $path = preg_replace('#^campus_event_management/app1_admin_president/#', '', $path);
    $path = preg_replace('#^campus_event_management/#', '', $path);
    $path = preg_replace('#^app1_admin_president/#', '', $path);
    return APP_BASE . '/' . $path;
}

?>
