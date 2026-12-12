<?php

require_once __DIR__ . '/config_app.php';

if (!defined('ACCESS_ALLOWED')) {
    define('ACCESS_ALLOWED', true);
}

if (isLoggedIn() && in_array(getUserType(), ['student', 'member'])) {
    redirectTo(getAppPath('dashboard.php'));
}

redirectTo(getAppPath('login.php'));
?>
