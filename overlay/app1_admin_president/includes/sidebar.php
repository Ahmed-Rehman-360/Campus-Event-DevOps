<?php
if (!defined('ACCESS_ALLOWED')) {
    die('Direct access not permitted');
}

$current_page = basename($_SERVER['PHP_SELF']);
$user_type = getUserType();
$user_id = getUserId();

// Define base path for the application
$app_base = '/app1_admin_president';

// Get statistics based on user type
$conn = getDBConnection();

if ($user_type === 'admin') {
    // Admin stats
    $pendingEventsStmt = $conn->query("SELECT COUNT(*) as count FROM events WHERE approval_status = 'waiting_approval'");
    $pendingEvents = $pendingEventsStmt->fetch_assoc()['count'];
    
    $pendingPresidentsStmt = $conn->query("SELECT COUNT(*) as count FROM presidents WHERE approval_status = 'pending'");
    $pendingPresidents = $pendingPresidentsStmt->fetch_assoc()['count'];
    
    $totalEventsStmt = $conn->query("SELECT COUNT(*) as count FROM events WHERE approval_status = 'approved'");
    $totalEvents = $totalEventsStmt->fetch_assoc()['count'];
    
} elseif ($user_type === 'president') {
    // President stats
    $pendingEventsStmt = $conn->prepare("SELECT COUNT(*) as count FROM events WHERE president_id = ? AND approval_status = 'waiting_approval'");
    $pendingEventsStmt->bind_param("i", $user_id);
    $pendingEventsStmt->execute();
    $pendingEvents = $pendingEventsStmt->get_result()->fetch_assoc()['count'];
    
    $upcomingEventsStmt = $conn->prepare("SELECT COUNT(*) as count FROM events WHERE president_id = ? AND approval_status = 'approved' AND event_date >= CURDATE()");
    $upcomingEventsStmt->bind_param("i", $user_id);
    $upcomingEventsStmt->execute();
    $upcomingEvents = $upcomingEventsStmt->get_result()->fetch_assoc()['count'];
    
    $pendingMembersStmt = $conn->prepare("SELECT COUNT(*) as count FROM society_members WHERE president_id = ? AND approval_status = 'pending'");
    $pendingMembersStmt->bind_param("i", $user_id);
    $pendingMembersStmt->execute();
    $pendingMembers = $pendingMembersStmt->get_result()->fetch_assoc()['count'];
    
    $totalMembersStmt = $conn->prepare("SELECT COUNT(*) as count FROM society_members WHERE president_id = ? AND approval_status = 'approved'");
    $totalMembersStmt->bind_param("i", $user_id);
    $totalMembersStmt->execute();
    $totalMembers = $totalMembersStmt->get_result()->fetch_assoc()['count'];
}
?>

<!-- Sidebar -->
<aside class="sidebar" id="sidebar">
    <div class="sidebar-header">
        <h5 class="mb-0">
            <i class="fas fa-th-large me-2"></i>
            <?php if ($user_type === 'admin'): ?>
                Admin Panel
            <?php elseif ($user_type === 'president'): ?>
                President Panel
            <?php endif; ?>
        </h5>
        <button class="btn btn-sm btn-link text-white d-lg-none" id="sidebarClose">
            <i class="fas fa-times"></i>
        </button>
    </div>

    <div class="sidebar-body">
        <!-- Quick Stats -->
        <div class="sidebar-stats mb-4">
            <h6 class="text-white-50 text-uppercase small mb-3">Quick Stats</h6>
            
            <?php if ($user_type === 'admin'): ?>
                <div class="stat-card mb-2">
                    <div class="stat-icon bg-warning">
                        <i class="fas fa-clock"></i>
                    </div>
                    <div class="stat-info">
                        <div class="stat-value"><?= $pendingEvents ?></div>
                        <div class="stat-label">Pending Events</div>
                    </div>
                </div>
                
                <div class="stat-card mb-2">
                    <div class="stat-icon bg-info">
                        <i class="fas fa-user-clock"></i>
                    </div>
                    <div class="stat-info">
                        <div class="stat-value"><?= $pendingPresidents ?></div>
                        <div class="stat-label">Pending Presidents</div>
                    </div>
                </div>
                
                <div class="stat-card">
                    <div class="stat-icon bg-success">
                        <i class="fas fa-calendar-check"></i>
                    </div>
                    <div class="stat-info">
                        <div class="stat-value"><?= $totalEvents ?></div>
                        <div class="stat-label">Total Events</div>
                    </div>
                </div>
            
            <?php elseif ($user_type === 'president'): ?>
                <div class="stat-card mb-2">
                    <div class="stat-icon bg-warning">
                        <i class="fas fa-clock"></i>
                    </div>
                    <div class="stat-info">
                        <div class="stat-value"><?= $pendingEvents ?></div>
                        <div class="stat-label">Pending Approval</div>
                    </div>
                </div>
                
                <div class="stat-card mb-2">
                    <div class="stat-icon bg-primary">
                        <i class="fas fa-calendar-alt"></i>
                    </div>
                    <div class="stat-info">
                        <div class="stat-value"><?= $upcomingEvents ?></div>
                        <div class="stat-label">Upcoming Events</div>
                    </div>
                </div>
                
                <div class="stat-card mb-2">
                    <div class="stat-icon bg-info">
                        <i class="fas fa-user-clock"></i>
                    </div>
                    <div class="stat-info">
                        <div class="stat-value"><?= $pendingMembers ?></div>
                        <div class="stat-label">Pending Members</div>
                    </div>
                </div>
                
                <div class="stat-card">
                    <div class="stat-icon bg-success">
                        <i class="fas fa-users"></i>
                    </div>
                    <div class="stat-info">
                        <div class="stat-value"><?= $totalMembers ?></div>
                        <div class="stat-label">Society Members</div>
                    </div>
                </div>
            <?php endif; ?>
        </div>

        <!-- Navigation Menu -->
        <nav class="sidebar-nav">
            <h6 class="text-white-50 text-uppercase small mb-3">Navigation</h6>
            
            <?php if ($user_type === 'admin'): ?>
                <!-- Admin Navigation -->
                <ul class="nav flex-column">
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'dashboard.php' ? 'active' : '' ?>" href="<?= $app_base ?>/dashboard.php">
                            <i class="fas fa-tachometer-alt"></i>
                            <span>Dashboard</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'pending_approvals.php' ? 'active' : '' ?>" href="<?= $app_base ?>/admin/pending_approvals.php">
                            <i class="fas fa-clock"></i>
                            <span>Pending Approvals</span>
                            <?php if (($pendingEvents + $pendingPresidents) > 0): ?>
                                <span class="badge bg-danger ms-auto"><?= $pendingEvents + $pendingPresidents ?></span>
                            <?php endif; ?>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'events.php' ? 'active' : '' ?>" href="<?= $app_base ?>/admin/events.php">
                            <i class="fas fa-calendar-alt"></i>
                            <span>All Events</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'presidents.php' ? 'active' : '' ?>" href="<?= $app_base ?>/admin/presidents.php">
                            <i class="fas fa-user-tie"></i>
                            <span>Presidents</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'reports.php' ? 'active' : '' ?>" href="<?= $app_base ?>/admin/reports.php">
                            <i class="fas fa-chart-bar"></i>
                            <span>Reports</span>
                        </a>
                    </li>
                </ul>
            
            <?php elseif ($user_type === 'president'): ?>
                <!-- President Navigation -->
                <ul class="nav flex-column">
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'dashboard.php' ? 'active' : '' ?>" href="<?= $app_base ?>/dashboard.php">
                            <i class="fas fa-tachometer-alt"></i>
                            <span>Dashboard</span>
                        </a>
                    </li>
                    
                    <li class="nav-item">
                        <div class="nav-section-title">
                            <i class="fas fa-calendar-alt"></i>
                            Events Management
                        </div>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'create_event.php' ? 'active' : '' ?>" href="<?= $app_base ?>/president/create_event.php">
                            <i class="fas fa-plus-circle"></i>
                            <span>Create Event</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'events.php' ? 'active' : '' ?>" href="<?= $app_base ?>/president/events.php">
                            <i class="fas fa-list"></i>
                            <span>All Events</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= strpos($current_page, 'event_') === 0 ? 'active' : '' ?>" href="<?= $app_base ?>/president/events.php?status=waiting_approval">
                            <i class="fas fa-hourglass-half"></i>
                            <span>Pending Events</span>
                            <?php if ($pendingEvents > 0): ?>
                                <span class="badge bg-warning ms-auto"><?= $pendingEvents ?></span>
                            <?php endif; ?>
                        </a>
                    </li>
                    
                    <li class="nav-item">
                        <div class="nav-section-title">
                            <i class="fas fa-users"></i>
                            Society Management
                        </div>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'members.php' ? 'active' : '' ?>" href="<?= $app_base ?>/president/members.php">
                            <i class="fas fa-user-friends"></i>
                            <span>Members</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'pending_members.php' ? 'active' : '' ?>" href="<?= $app_base ?>/president/pending_members.php">
                            <i class="fas fa-user-clock"></i>
                            <span>Pending Members</span>
                            <?php if ($pendingMembers > 0): ?>
                                <span class="badge bg-info ms-auto"><?= $pendingMembers ?></span>
                            <?php endif; ?>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'designations.php' ? 'active' : '' ?>" href="<?= $app_base ?>/president/designations.php">
                            <i class="fas fa-user-tag"></i>
                            <span>Designations</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'duties.php' ? 'active' : '' ?>" href="<?= $app_base ?>/president/duties.php">
                            <i class="fas fa-tasks"></i>
                            <span>Duty Management</span>
                        </a>
                    </li>
                </ul>
            <?php endif; ?>
        </nav>
    </div>

    <!-- Sidebar Footer -->
    <div class="sidebar-footer">
        <div class="user-info-sidebar">
            <div class="user-avatar-sidebar">
                <?php
                $profile = getUserProfile($user_type, $user_id);
                if ($profile && !empty($profile['profile_image'])):
                ?>
                    <img src="<?= htmlspecialchars($profile['profile_image']) ?>" alt="Profile">
                <?php else: ?>
                    <i class="fas fa-user-circle"></i>
                <?php endif; ?>
            </div>
            <div class="user-details-sidebar">
                <div class="user-name"><?= htmlspecialchars($_SESSION['user_name']) ?></div>
                <div class="user-role"><?= ucfirst($user_type) ?></div>
            </div>
        </div>
        <a href="<?= $app_base ?>/logout.php" class="btn btn-sm btn-outline-light w-100 mt-2">
            <i class="fas fa-sign-out-alt me-1"></i>Logout
        </a>
    </div>
</aside>

<!-- Sidebar Overlay for Mobile -->
<div class="sidebar-overlay" id="sidebarOverlay"></div>

<!-- Sidebar Toggle Button (Mobile) -->
<button class="btn btn-primary sidebar-toggle d-lg-none" id="sidebarToggle">
    <i class="fas fa-bars"></i>
</button>