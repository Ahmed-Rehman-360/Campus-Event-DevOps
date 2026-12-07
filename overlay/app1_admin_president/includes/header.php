<?php
if (!defined('ACCESS_ALLOWED')) {
    die('Direct access not permitted');
}

// Define base path for the application
$app_base = '/app1_admin_president';

// Get current page for active menu highlighting
$current_page = basename($_SERVER['PHP_SELF']);
$user_type = getUserType();
$user_id = getUserId();
$user_name = $_SESSION['user_name'] ?? 'User';

// Get unread notifications count
$conn = getDBConnection();
$notifStmt = $conn->prepare("SELECT COUNT(*) as unread_count FROM notifications WHERE user_type = ? AND user_id = ? AND is_read = FALSE");
$notifStmt->bind_param("si", $user_type, $user_id);
$notifStmt->execute();
$unread_count = $notifStmt->get_result()->fetch_assoc()['unread_count'];
$notifStmt->close();
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta http-equiv="X-UA-Compatible" content="IE=edge">
    <title><?= $page_title ?? 'Campus Event Management System' ?></title>
    
    <!-- Bootstrap CSS -->
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.2/dist/css/bootstrap.min.css" rel="stylesheet">
    
    <!-- Font Awesome -->
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    
    <!-- Custom CSS -->
    <link rel="stylesheet" href="<?= $app_base ?>/assets/css/style.css">
    
    <!-- Additional Page CSS -->
    <?php if (isset($additional_css)): ?>
        <?= $additional_css ?>
    <?php endif; ?>
</head>
<body>
    <!-- Top Navigation Bar -->
    <nav class="navbar navbar-expand-lg navbar-dark bg-primary-gradient fixed-top">
        <div class="container-fluid">
            <!-- Brand Logo -->
            <a class="navbar-brand d-flex align-items-center" href="<?= $app_base ?>/dashboard.php">
                <i class="fas fa-graduation-cap me-2 fs-4"></i>
                <span class="fw-bold">Campus Events</span>
            </a>

            <!-- Mobile Toggle Button -->
            <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#navbarContent">
                <span class="navbar-toggler-icon"></span>
            </button>

            <!-- Navbar Content -->
            <div class="collapse navbar-collapse" id="navbarContent">
                <ul class="navbar-nav ms-auto align-items-lg-center">
                    
                    <?php if ($user_type === 'admin'): ?>
                        <!-- Admin Menu Items -->
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'dashboard.php' ? 'active' : '' ?>" href="<?= $app_base ?>/dashboard.php">
                                <i class="fas fa-tachometer-alt me-1"></i>Dashboard
                            </a>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'events.php' ? 'active' : '' ?>" href="<?= $app_base ?>/admin/events.php">
                                <i class="fas fa-calendar-alt me-1"></i>Events
                            </a>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'pending_approvals.php' ? 'active' : '' ?>" href="<?= $app_base ?>/admin/pending_approvals.php">
                                <i class="fas fa-clock me-1"></i>Approvals
                                <?php if ($unread_count > 0): ?>
                                    <span class="badge bg-danger rounded-pill"><?= $unread_count ?></span>
                                <?php endif; ?>
                            </a>
                        </li>
                    
                    <?php elseif ($user_type === 'president'): ?>
                        <!-- President Menu Items -->
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'dashboard.php' ? 'active' : '' ?>" href="<?= $app_base ?>/dashboard.php">
                                <i class="fas fa-tachometer-alt me-1"></i>Dashboard
                            </a>
                        </li>
                        <li class="nav-item dropdown">
                            <a class="nav-link dropdown-toggle" href="#" role="button" data-bs-toggle="dropdown">
                                <i class="fas fa-calendar-alt me-1"></i>Events
                            </a>
                            <ul class="dropdown-menu">
                                <li><a class="dropdown-item" href="<?= $app_base ?>/president/events.php">
                                    <i class="fas fa-list me-2"></i>All Events
                                </a></li>
                                <li><a class="dropdown-item" href="<?= $app_base ?>/president/create_event.php">
                                    <i class="fas fa-plus-circle me-2"></i>Create Event
                                </a></li>
                            </ul>
                        </li>
                        <li class="nav-item dropdown">
                            <a class="nav-link dropdown-toggle" href="#" role="button" data-bs-toggle="dropdown">
                                <i class="fas fa-users me-1"></i>Society
                            </a>
                            <ul class="dropdown-menu">
                                <li><a class="dropdown-item" href="<?= $app_base ?>/president/members.php">
                                    <i class="fas fa-user-friends me-2"></i>Members
                                </a></li>
                                <li><a class="dropdown-item" href="<?= $app_base ?>/president/designations.php">
                                    <i class="fas fa-user-tag me-2"></i>Designations
                                </a></li>
                                <li><a class="dropdown-item" href="<?= $app_base ?>/president/pending_members.php">
                                    <i class="fas fa-user-clock me-2"></i>Pending Approvals
                                </a></li>
                            </ul>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'duties.php' ? 'active' : '' ?>" href="<?= $app_base ?>/president/duties.php">
                                <i class="fas fa-tasks me-1"></i>Duties
                            </a>
                        </li>
                    
                    <?php elseif ($user_type === 'student'): ?>
                        <!-- Student Menu Items -->
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'dashboard.php' ? 'active' : '' ?>" href="<?= $app_base ?>/dashboard.php">
                                <i class="fas fa-home me-1"></i>Home
                            </a>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'events.php' ? 'active' : '' ?>" href="<?= $app_base ?>/events.php">
                                <i class="fas fa-calendar-alt me-1"></i>Events
                            </a>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'my_events.php' ? 'active' : '' ?>" href="<?= $app_base ?>/my_events.php">
                                <i class="fas fa-ticket-alt me-1"></i>My Events
                            </a>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'winners.php' ? 'active' : '' ?>" href="<?= $app_base ?>/winners.php">
                                <i class="fas fa-trophy me-1"></i>Winners
                            </a>
                        </li>
                    
                    <?php elseif ($user_type === 'member'): ?>
                        <!-- Society Member Menu Items -->
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'dashboard.php' ? 'active' : '' ?>" href="<?= $app_base ?>/dashboard.php">
                                <i class="fas fa-home me-1"></i>Home
                            </a>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'events.php' ? 'active' : '' ?>" href="<?= $app_base ?>/events.php">
                                <i class="fas fa-calendar-alt me-1"></i>Events
                            </a>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'my_duties.php' ? 'active' : '' ?>" href="<?= $app_base ?>/my_duties.php">
                                <i class="fas fa-clipboard-list me-1"></i>My Duties
                            </a>
                        </li>
                        <li class="nav-item">
                            <a class="nav-link <?= $current_page === 'my_events.php' ? 'active' : '' ?>" href="<?= $app_base ?>/my_events.php">
                                <i class="fas fa-ticket-alt me-1"></i>My Events
                            </a>
                        </li>
                    <?php endif; ?>

                    <!-- Notifications Dropdown -->
                    <li class="nav-item dropdown">
                        <a class="nav-link position-relative" href="#" role="button" data-bs-toggle="dropdown">
                            <i class="fas fa-bell fs-5"></i>
                            <?php if ($unread_count > 0): ?>
                                <span class="position-absolute top-0 start-100 translate-middle badge rounded-pill bg-danger">
                                    <?= $unread_count > 9 ? '9+' : $unread_count ?>
                                </span>
                            <?php endif; ?>
                        </a>
                        <ul class="dropdown-menu dropdown-menu-end notification-dropdown">
                            <li class="dropdown-header d-flex justify-content-between align-items-center">
                                <span class="fw-bold">Notifications</span>
                                <?php if ($unread_count > 0): ?>
<a href="<?= getAppPath('/backend/ajax/mark_notification_read.php') ?>" class="text-primary text-decoration-none small">Mark all read</a>

                                <?php endif; ?>
                            </li>
                            <li><hr class="dropdown-divider"></li>
                            <div class="notification-list" id="notificationList">
                                <!-- Notifications loaded via AJAX -->
                                <li class="text-center py-2">
                                    <div class="spinner-border spinner-border-sm text-primary" role="status">
                                        <span class="visually-hidden">Loading...</span>
                                    </div>
                                </li>
                            </div>
                            <li><hr class="dropdown-divider"></li>
                            <li><a class="dropdown-item text-center text-primary" href="<?= $app_base ?>/shared/notifications.php">View All Notifications</a></li>
                        </ul>
                    </li>

                    <!-- User Profile Dropdown -->
                    <li class="nav-item dropdown">
                        <a class="nav-link dropdown-toggle d-flex align-items-center" href="#" role="button" data-bs-toggle="dropdown">
                            <div class="user-avatar me-2">
                                <?php
                                $profile = getUserProfile($user_type, $user_id);
                                if ($profile && !empty($profile['profile_image'])):
                                ?>
                                    <img src="<?= htmlspecialchars($profile['profile_image']) ?>" alt="Profile">
                                <?php else: ?>
                                    <i class="fas fa-user-circle fs-4"></i>
                                <?php endif; ?>
                            </div>
                            <span class="d-none d-md-inline"><?= htmlspecialchars($user_name) ?></span>
                        </a>
                        <ul class="dropdown-menu dropdown-menu-end">
                            <li class="dropdown-header">
                                <div class="text-muted small text-uppercase">
                                    <?= ucfirst($user_type) ?>
                                </div>
                                <div class="fw-bold"><?= htmlspecialchars($user_name) ?></div>
                            </li>
                            <li><hr class="dropdown-divider"></li>
                            <li><a class="dropdown-item" href="<?= $app_base ?>/shared/profile.php">
                                <i class="fas fa-user me-2"></i>My Profile
                            </a></li>
                            <li><a class="dropdown-item" href="<?= $app_base ?>/shared/change_password.php">
                                <i class="fas fa-key me-2"></i>Change Password
                            </a></li>
                            <li><hr class="dropdown-divider"></li>
                            <li><a class="dropdown-item text-danger" href="<?= $app_base ?>/logout.php">
                                <i class="fas fa-sign-out-alt me-2"></i>Logout
                            </a></li>
                        </ul>
                    </li>
                </ul>
            </div>
        </div>
    </nav>

    <!-- Main Content Wrapper -->
    <div class="main-wrapper">
        <?php if (isset($show_sidebar) && $show_sidebar): ?>
            <?php include __DIR__ . '/sidebar.php'; ?>
        <?php endif; ?>
        
        <main class="main-content <?= isset($show_sidebar) && $show_sidebar ? 'with-sidebar' : '' ?>">
            <div class="container-fluid py-4"><?php // Content starts here ?>