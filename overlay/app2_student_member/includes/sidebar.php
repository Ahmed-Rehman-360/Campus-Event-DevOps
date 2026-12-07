<?php
if (!defined('ACCESS_ALLOWED')) die('Direct access not permitted');

$current_page = basename($_SERVER['PHP_SELF']);
$user_type = getUserType();
$user_id = getUserId();

// Define base path
$app_base = '/app2_student_member';

$conn = getDBConnection();

if ($user_type === 'student') {
    $stmt = $conn->prepare("SELECT COUNT(*) as count FROM event_registrations WHERE student_id = ?");
    $stmt->bind_param("i", $user_id);
    $stmt->execute();
    $my_events = $stmt->get_result()->fetch_assoc()['count'];
    
    $stmt = $conn->query("SELECT COUNT(*) as count FROM events WHERE approval_status = 'approved' AND event_date >= CURDATE()");
    $upcoming = $stmt->fetch_assoc()['count'];
} else {
    $stmt = $conn->prepare("SELECT COUNT(*) as count FROM event_duties WHERE member_id = ? AND status = 'pending'");
    $stmt->bind_param("i", $user_id);
    $stmt->execute();
    $pending_duties = $stmt->get_result()->fetch_assoc()['count'];
    
    $stmt = $conn->prepare("SELECT COUNT(*) as count FROM event_duties WHERE member_id = ? AND status = 'accepted'");
    $stmt->bind_param("i", $user_id);
    $stmt->execute();
    $accepted_duties = $stmt->get_result()->fetch_assoc()['count'];
}
?>

<aside class="sidebar" id="sidebar">
    <div class="sidebar-header">
        <h5 class="mb-0">
            <i class="fas fa-th-large me-2"></i>
            <?= ucfirst($user_type) ?> Panel
        </h5>
        <button class="btn btn-sm btn-link text-white d-lg-none" id="sidebarClose">
            <i class="fas fa-times"></i>
        </button>
    </div>

    <div class="sidebar-body">
        <div class="sidebar-stats mb-4">
            <h6 class="text-white-50 text-uppercase small mb-3">Quick Stats</h6>
            
            <?php if ($user_type === 'student'): ?>
                <div class="stat-card mb-2">
                    <div class="stat-icon bg-primary"><i class="fas fa-ticket-alt"></i></div>
                    <div class="stat-info">
                        <div class="stat-value"><?= $my_events ?></div>
                        <div class="stat-label">My Events</div>
                    </div>
                </div>
                <div class="stat-card">
                    <div class="stat-icon bg-info"><i class="fas fa-calendar-alt"></i></div>
                    <div class="stat-info">
                        <div class="stat-value"><?= $upcoming ?></div>
                        <div class="stat-label">Upcoming Events</div>
                    </div>
                </div>
            <?php else: ?>
                <div class="stat-card mb-2">
                    <div class="stat-icon bg-warning"><i class="fas fa-clock"></i></div>
                    <div class="stat-info">
                        <div class="stat-value"><?= $pending_duties ?></div>
                        <div class="stat-label">Pending Duties</div>
                    </div>
                </div>
                <div class="stat-card">
                    <div class="stat-icon bg-success"><i class="fas fa-check-circle"></i></div>
                    <div class="stat-info">
                        <div class="stat-value"><?= $accepted_duties ?></div>
                        <div class="stat-label">Accepted Duties</div>
                    </div>
                </div>
            <?php endif; ?>
        </div>

        <nav class="sidebar-nav">
            <h6 class="text-white-50 text-uppercase small mb-3">Navigation</h6>
            
            <?php if ($user_type === 'student'): ?>
                <ul class="nav flex-column">
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'dashboard.php' ? 'active' : '' ?>" href="<?= $app_base ?>/dashboard.php">
                            <i class="fas fa-home"></i><span>Dashboard</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'events.php' ? 'active' : '' ?>" href="<?= $app_base ?>/student/events.php">
                            <i class="fas fa-calendar-alt"></i><span>Browse Events</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'my_events.php' ? 'active' : '' ?>" href="<?= $app_base ?>/student/my_events.php">
                            <i class="fas fa-ticket-alt"></i><span>My Events</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'winners.php' ? 'active' : '' ?>" href="<?= $app_base ?>/student/winners.php">
                            <i class="fas fa-trophy"></i><span>Winners</span>
                        </a>
                    </li>
                </ul>
            <?php else: ?>
                <ul class="nav flex-column">
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'dashboard.php' ? 'active' : '' ?>" href="<?= $app_base ?>/dashboard.php">
                            <i class="fas fa-home"></i><span>Dashboard</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'my_duties.php' ? 'active' : '' ?>" href="<?= $app_base ?>/member/my_duties.php">
                            <i class="fas fa-clipboard-list"></i>
                            <span>My Duties</span>
                            <?php if ($pending_duties > 0): ?>
                                <span class="badge bg-warning ms-auto"><?= $pending_duties ?></span>
                            <?php endif; ?>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'events.php' ? 'active' : '' ?>" href="<?= $app_base ?>/member/events.php">
                            <i class="fas fa-calendar-alt"></i><span>Browse Events</span>
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link <?= $current_page === 'my_events.php' ? 'active' : '' ?>" href="<?= $app_base ?>/member/my_events.php">
                            <i class="fas fa-ticket-alt"></i><span>My Events</span>
                        </a>
                    </li>
                </ul>
            <?php endif; ?>
        </nav>
    </div>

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

<div class="sidebar-overlay" id="sidebarOverlay"></div>
<button class="btn btn-primary sidebar-toggle d-lg-none" id="sidebarToggle">
    <i class="fas fa-bars"></i>
</button>