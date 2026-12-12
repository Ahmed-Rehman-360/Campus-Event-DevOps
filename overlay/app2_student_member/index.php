<?php

require_once __DIR__ . '/config_app.php';

if (isLoggedIn() && in_array(getUserType(), ['student', 'member'])) {
    redirectTo(getAppPath('dashboard.php'));
}

redirectTo(getAppPath('login.php'));
?>