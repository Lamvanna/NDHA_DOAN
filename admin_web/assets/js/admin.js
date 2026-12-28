/**
 * MEKONG FOOD AI - Admin Dashboard Script
 * Full CRUD, Image Upload, Confirm Modals & Analytics powered by FastAPI Backend (/api)
 */

const isLocalStaticPreview =
  window.location.protocol === 'file:' ||
  ((window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1') &&
    window.location.port !== '8000');

const API_ORIGIN = isLocalStaticPreview ? 'http://localhost:8000' : window.location.origin;
const API_BASE = `${API_ORIGIN}/api`;

let authToken = localStorage.getItem('mekong_admin_token') || '';
let currentUser = JSON.parse(localStorage.getItem('mekong_admin_user') || 'null');
let currentViewId = 'view-dashboard';

const charts = {};
let allFoodsData = [];
let categoriesCache = [];
let provincesCache = [];
let allImagesData = [];
let currentImageGroup = 'all';
let allIngredientsData = [];
let allUsersData = [];
let currentRecogStatus = '';
let pendingConfirmAction = null;
let lastDashboardData = null;
let lastDashboardFetchedAt = 0;
let recogChartMode = 'date';

const CATEGORY_FA_ICONS = {
  soup_kitchen: 'fa-bowl-food',
  bakery_dining: 'fa-cookie-bite',
  temple_buddhist: 'fa-gopuram',
  ramen_dining: 'fa-fire-burner',
  outdoor_grill: 'fa-fire',
  icecream: 'fa-ice-cream',
  restaurant: 'fa-utensils',
};

// ================= INITIALIZATION =================
document.addEventListener('DOMContentLoaded', () => {
  initTheme();
  initSidebarState();
  setupNavigation();
  checkAuth();
});

// ================= THEME (LIGHT / DARK) =================
function initTheme() {
  const saved = localStorage.getItem('mekong_admin_theme');
  const prefersDark = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches;
  const theme = saved || (prefersDark ? 'dark' : 'light');
  applyTheme(theme);
}

function applyTheme(theme) {
  document.documentElement.setAttribute('data-theme', theme);
  const btn = document.getElementById('theme-toggle-btn');
  if (btn) {
    const icon = btn.querySelector('i');
    if (icon) {
      icon.className = theme === 'dark' ? 'fas fa-sun' : 'fas fa-moon';
    }
    btn.title = theme === 'dark' ? 'Chuyển sang giao diện Sáng' : 'Chuyển sang giao diện Tối';
  }
}

function toggleTheme() {
  const current = document.documentElement.getAttribute('data-theme') || 'light';
  const next = current === 'dark' ? 'light' : 'dark';
  localStorage.setItem('mekong_admin_theme', next);
  applyTheme(next);
  if (currentViewId === 'view-dashboard' && lastDashboardData) {
    renderDashboardCharts(lastDashboardData);
  } else if (currentViewId === 'view-ai-evaluation') {
    loadAIEvaluation();
  }
}

function getChartTheme() {
  const isDark = document.documentElement.getAttribute('data-theme') === 'dark';
  return {
    gridColor: isDark ? '#22332A' : '#EEF3EE',
    textColor: isDark ? '#8BA396' : '#687A6F',
    surfaceColor: isDark ? '#14201A' : '#FFFFFF',
    primary: isDark ? '#349A64' : '#256343',
    primaryFill: isDark ? 'rgba(52, 154, 100, 0.22)' : 'rgba(37, 99, 67, 0.12)',
    accent: isDark ? '#F5A547' : '#F39A35',
    info: isDark ? '#38BDF8' : '#0284C7',
    brown: isDark ? '#D4A373' : '#7B5033',
  };
}

// ================= COLLAPSIBLE SIDEBAR =================
function initSidebarState() {
  const collapsed = localStorage.getItem('mekong_admin_sidebar_collapsed') === 'true';
  document.body.classList.toggle('sidebar-collapsed', collapsed);
  updateCollapseButtonIcon(collapsed);
  document.querySelectorAll('.sidebar-nav .nav-item').forEach((item) => {
    const label = item.querySelector('span')?.textContent?.trim();
    if (label) item.setAttribute('title', label);
  });
}

function toggleSidebarCollapse() {
  const collapsed = !document.body.classList.contains('sidebar-collapsed');
  document.body.classList.toggle('sidebar-collapsed', collapsed);
  localStorage.setItem('mekong_admin_sidebar_collapsed', String(collapsed));
  updateCollapseButtonIcon(collapsed);
}

function updateCollapseButtonIcon(collapsed) {
  const btn = document.getElementById('sidebar-collapse-btn');
  if (!btn) return;
  const icon = btn.querySelector('i');
  if (icon) {
    icon.className = collapsed ? 'fas fa-angles-right' : 'fas fa-angles-left';
  }
}

// ================= UI STATE HELPERS =================
function debounce(fn, delay = 300) {
  let timer;
  return (...args) => {
    clearTimeout(timer);
    timer = setTimeout(() => fn(...args), delay);
  };
}

function renderTableSkeleton(tbodyId, cols, rows = 5) {
  const tbody = document.getElementById(tbodyId);
  if (!tbody) return;
  const rowHtml = Array.from({ length: rows })
    .map(
      () => `<tr>${Array.from({ length: cols })
        .map((_, idx) => `<td><div class="skeleton skeleton-line ${idx % 2 === 0 ? 'medium' : 'short'}"></div></td>`)
        .join('')}</tr>`
    )
    .join('');
  tbody.innerHTML = rowHtml;
}

function renderEmptyBox(title, sub = '', iconClass = 'fa-inbox') {
  return `
    <div class="state-box">
      <div class="state-box-icon"><i class="fas ${iconClass}"></i></div>
      <h4>${escapeHtml(title)}</h4>
      ${sub ? `<p>${escapeHtml(sub)}</p>` : ''}
    </div>
  `;
}

function renderErrorBox(message, retryFnCall) {
  return `
    <div class="state-box error">
      <div class="state-box-icon"><i class="fas fa-triangle-exclamation"></i></div>
      <h4>Không thể tải dữ liệu</h4>
      <p>${escapeHtml(message)}</p>
      <button type="button" class="btn btn-outline btn-sm" onclick="${retryFnCall}">
        <i class="fas fa-rotate-right"></i> Thử lại
      </button>
    </div>
  `;
}

function renderTableEmpty(tbodyId, cols, title, sub = '', iconClass = 'fa-inbox') {
  const tbody = document.getElementById(tbodyId);
  if (!tbody) return;
  tbody.innerHTML = `<tr><td colspan="${cols}">${renderEmptyBox(title, sub, iconClass)}</td></tr>`;
}

function renderTableError(tbodyId, cols, message, retryFnCall) {
  const tbody = document.getElementById(tbodyId);
  if (!tbody) return;
  tbody.innerHTML = `<tr><td colspan="${cols}">${renderErrorBox(message, retryFnCall)}</td></tr>`;
}

function checkAuth() {
  const overlay = document.getElementById('login-overlay');
  if (!authToken || !currentUser) {
    if (overlay) overlay.style.display = 'flex';
    return;
  }
  if (overlay) overlay.style.display = 'none';
  updateAdminProfileUI();
  ensureReferenceData().then(() => loadViewData(currentViewId));
}

function resolveMediaUrl(url) {
  if (!url) return '';
  if (url.startsWith('http://') || url.startsWith('https://')) return url;
  if (url.startsWith('/')) return `${API_ORIGIN}${url}`;
  return `${API_ORIGIN}/${url}`;
}

function escapeHtml(value) {
  if (value === null || value === undefined) return '';
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function toSlug(text) {
  return String(text || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/đ/g, 'd')
    .replace(/Đ/g, 'd')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '');
}

async function apiFetch(endpoint, options = {}) {
  const headers = { ...(options.headers || {}) };
  if (authToken && !headers.Authorization) {
    headers.Authorization = `Bearer ${authToken}`;
  }
  if (options.body && typeof options.body === 'string' && !headers['Content-Type']) {
    headers['Content-Type'] = 'application/json';
  }

  const res = await fetch(`${API_BASE}${endpoint}`, { ...options, headers });
  if (res.status === 401 && endpoint !== '/auth/login') {
    showToast('Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại.', 'error');
    setTimeout(handleLogout, 900);
    throw new Error('Unauthorized');
  }
  if (res.status === 204) return null;

  const text = await res.text();
  let data = null;
  try {
    data = text ? JSON.parse(text) : null;
  } catch {
    data = text;
  }

  if (!res.ok) {
    const detail = (data && data.detail) || `Lỗi máy chủ (${res.status})`;
    throw new Error(detail);
  }
  if (options.method && options.method !== 'GET') {
    lastDashboardFetchedAt = 0;
  }
  return data;
}

// ================= CONFIRM MODAL =================
function openConfirmModal({ title, message, okText = 'Xác nhận xóa', iconClass = 'fa-trash-alt', isWarn = false, onConfirm }) {
  document.getElementById('confirm-title').textContent = title;
  document.getElementById('confirm-message').textContent = message;
  const iconWrap = document.getElementById('confirm-icon-wrap');
  iconWrap.className = isWarn ? 'confirm-icon warn' : 'confirm-icon';
  iconWrap.innerHTML = `<i class="fas ${iconClass}"></i>`;

  const okBtn = document.getElementById('confirm-ok-btn');
  okBtn.className = isWarn ? 'btn btn-accent' : 'btn btn-danger';
  okBtn.textContent = okText;

  pendingConfirmAction = onConfirm;
  okBtn.onclick = async () => {
    okBtn.disabled = true;
    try {
      if (pendingConfirmAction) await pendingConfirmAction();
      closeModal('modal-confirm');
    } finally {
      okBtn.disabled = false;
      pendingConfirmAction = null;
    }
  };
  openModal('modal-confirm');
}

// ================= LOGIN / LOGOUT =================
function togglePasswordVisibility(inputId, btn) {
  const input = document.getElementById(inputId);
  if (!input) return;
  const icon = btn.querySelector('i');
  if (input.type === 'password') {
    input.type = 'text';
    if (icon) icon.className = 'fas fa-eye-slash';
  } else {
    input.type = 'password';
    if (icon) icon.className = 'fas fa-eye';
  }
}

async function handleLogin(event) {
  event.preventDefault();
  const email = document.getElementById('login-email').value.trim();
  const password = document.getElementById('login-password').value;
  const errBox = document.getElementById('login-error');
  const submitBtn = document.getElementById('login-submit-btn');

  errBox.style.display = 'none';
  submitBtn.disabled = true;
  submitBtn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Đang xác thực...';

  try {
    const data = await apiFetch('/auth/login', {
      method: 'POST',
      body: JSON.stringify({ email, password }),
    });

    if (data.role !== 'admin') {
      throw new Error('Tài khoản này không có quyền Quản trị viên (Admin).');
    }

    authToken = data.access_token;
    currentUser = data;
    localStorage.setItem('mekong_admin_token', authToken);
    localStorage.setItem('mekong_admin_user', JSON.stringify(currentUser));

    document.getElementById('login-overlay').style.display = 'none';
    showToast('Đăng nhập Quản trị viên thành công!');
    updateAdminProfileUI();
    await ensureReferenceData();
    loadViewData('view-dashboard');
  } catch (err) {
    errBox.textContent = err.message;
    errBox.style.display = 'block';
  } finally {
    submitBtn.disabled = false;
    submitBtn.innerHTML = '<i class="fas fa-sign-in-alt"></i> Đăng Nhập Quản Trị';
  }
}

function handleLogout() {
  localStorage.removeItem('mekong_admin_token');
  localStorage.removeItem('mekong_admin_user');
  authToken = '';
  currentUser = null;
  location.reload();
}

function updateAdminProfileUI() {
  if (!currentUser) return;
  const name = currentUser.full_name || 'Admin';
  document.getElementById('admin-display-name').textContent = name;
  document.getElementById('admin-email').textContent = currentUser.email || '';
  const initialEl = document.getElementById('admin-avatar-initial');
  if (initialEl) initialEl.textContent = name.trim().charAt(0).toUpperCase() || 'A';
}

// ================= NAVIGATION & SIDEBAR =================
function toggleSidebar(forceState) {
  const sidebar = document.getElementById('sidebar');
  const backdrop = document.getElementById('sidebar-backdrop');
  if (!sidebar || !backdrop) return;
  const open = typeof forceState === 'boolean' ? forceState : !sidebar.classList.contains('open');
  sidebar.classList.toggle('open', open);
  backdrop.classList.toggle('open', open);
}

function setupNavigation() {
  document.querySelectorAll('.nav-item').forEach((item) => {
    item.addEventListener('click', () => {
      const targetView = item.getAttribute('data-view');
      switchView(targetView);
      toggleSidebar(false);
    });
  });
}

function switchView(viewId) {
  currentViewId = viewId;
  document.querySelectorAll('.nav-item').forEach((el) => el.classList.remove('active'));
  const activeNav = document.querySelector(`.nav-item[data-view="${viewId}"]`);
  if (activeNav) activeNav.classList.add('active');

  document.querySelectorAll('.admin-view').forEach((v) => v.classList.remove('active'));
  const target = document.getElementById(viewId);
  if (target) target.classList.add('active');

  const titleEl = document.getElementById('current-view-title');
  if (titleEl && activeNav) {
    titleEl.textContent = activeNav.querySelector('span').textContent;
  }
  loadViewData(viewId);
}

function refreshCurrentView() {
  lastDashboardFetchedAt = 0;
  loadViewData(currentViewId, true);
  showToast('Đã làm mới dữ liệu!');
}

function loadViewData(viewId, forceRefresh = false) {
  if (viewId === 'view-dashboard') loadDashboard(forceRefresh);
  else if (viewId === 'view-foods') loadFoodsTable();
  else if (viewId === 'view-categories') loadCategoriesTable();
  else if (viewId === 'view-provinces') loadProvincesTable();
  else if (viewId === 'view-images') loadImagesGallery();
  else if (viewId === 'view-ingredients') loadIngredientsTable();
  else if (viewId === 'view-recognitions') loadRecognitionsTable();
  else if (viewId === 'view-ai-models') loadAIModelsTable();
  else if (viewId === 'view-ai-evaluation') loadAIEvaluation();
  else if (viewId === 'view-reports') loadReportsView();
  else if (viewId === 'view-users') loadUsersTable();
  else if (viewId === 'view-feedbacks') loadFeedbacksTable();
  else if (viewId === 'view-activity-logs') loadActivityLogsTable();
  else if (viewId === 'view-notifications') resetBroadcastFormIfNeeded();
  else if (viewId === 'view-settings') loadSettingsView();
  else if (viewId === 'view-profile') loadProfileView();
}

async function ensureReferenceData() {
  try {
    const [cats, provs] = await Promise.all([
      apiFetch('/categories'),
      apiFetch('/provinces'),
    ]);
    categoriesCache = cats || [];
    provincesCache = provs || [];
    populateFoodFilterSelect();
    populateFoodFormDropdowns();
  } catch (err) {
    console.warn('Could not load reference categories/provinces:', err.message);
  }
}

function populateFoodFilterSelect() {
  const catFilter = document.getElementById('food-cat-filter');
  if (!catFilter) return;
  const currentVal = catFilter.value;
  catFilter.innerHTML = '<option value="">Tất cả danh mục</option>';
  categoriesCache.forEach((c) => {
    catFilter.innerHTML += `<option value="${c.id}">${escapeHtml(c.name)}</option>`;
  });
  catFilter.value = currentVal;
}

function populateFoodFormDropdowns() {
  const catSelect = document.getElementById('food-category');
  const provSelect = document.getElementById('food-province');
  if (catSelect) {
    const prevCat = catSelect.value;
    catSelect.innerHTML = categoriesCache.map((c) => `<option value="${c.id}">${escapeHtml(c.name)}</option>`).join('');
    if (prevCat) catSelect.value = prevCat;
  }
  if (provSelect) {
    const prevProv = provSelect.value;
    provSelect.innerHTML = provincesCache.map((p) => `<option value="${p.id}">${escapeHtml(p.name)}</option>`).join('');
    if (prevProv) provSelect.value = prevProv;
  }
}

// ================= 1. DASHBOARD =================
function setDashboardSkeleton(loading) {
  const kpiIds = [
    'stat-total-users',
    'stat-total-foods',
    'stat-total-recog',
    'stat-total-views',
    'stat-new-users-7d',
    'stat-successful-recog',
    'stat-success-rate',
    'stat-avg-inference',
  ];
  if (loading) {
    kpiIds.forEach((id) => {
      const el = document.getElementById(id);
      if (el) el.innerHTML = '<div class="skeleton skeleton-kpi"></div>';
    });
    renderTableSkeleton('top-foods-tbody', 5, 4);
    const feed = document.getElementById('recent-activity-list');
    if (feed) {
      feed.innerHTML = Array.from({ length: 4 })
        .map(() => '<div class="activity-item"><div class="skeleton skeleton-line"></div></div>')
        .join('');
    }
  }
}

async function loadDashboard(forceRefresh = false) {
  const errBanner = document.getElementById('dashboard-error-banner');
  if (errBanner) errBanner.innerHTML = '';

  const isCacheValid = !forceRefresh && lastDashboardData && (Date.now() - lastDashboardFetchedAt) < 15000;
  if (!isCacheValid) {
    setDashboardSkeleton(true);
  }

  try {
    const stats = isCacheValid
      ? lastDashboardData
      : await apiFetch(forceRefresh ? '/admin/dashboard?refresh=true' : '/admin/dashboard');
    lastDashboardData = stats || {};
    if (!isCacheValid) {
      lastDashboardFetchedAt = Date.now();
    }

    document.getElementById('stat-total-users').textContent = (stats?.total_users ?? 0).toLocaleString('vi-VN');
    document.getElementById('stat-total-foods').textContent = (stats?.total_foods ?? 0).toLocaleString('vi-VN');
    document.getElementById('stat-total-recog').textContent = (stats?.total_recognitions ?? 0).toLocaleString('vi-VN');
    document.getElementById('stat-total-views').textContent = (stats?.total_views ?? 0).toLocaleString('vi-VN');
    document.getElementById('stat-new-users-7d').textContent = (stats?.new_users_7d ?? 0).toLocaleString('vi-VN');
    document.getElementById('stat-successful-recog').textContent = (stats?.successful_recognitions ?? 0).toLocaleString('vi-VN');
    document.getElementById('stat-success-rate').textContent = `${stats?.success_rate_percentage ?? 0}%`;
    document.getElementById('stat-avg-inference').textContent = `${stats?.avg_inference_ms ?? 0} ms`;

    renderDashboardCharts(stats);
    renderTopFoodsTable(stats?.top_recognized_foods || []);
    renderRecentActivity(stats?.recent_activity || []);
  } catch (e) {
    if (errBanner) {
      errBanner.innerHTML = `
        <div class="error-banner">
          <span><i class="fas fa-triangle-exclamation"></i> Không tải được Dashboard: ${escapeHtml(e.message)}</span>
          <button type="button" class="btn btn-outline btn-sm" onclick="loadDashboard()">
            <i class="fas fa-rotate-right"></i> Thử lại
          </button>
        </div>
      `;
    }
    showToast(`Không tải được Dashboard: ${e.message}`, 'error');
  }
}

function switchRecogChartMode(mode, btn) {
  recogChartMode = mode;
  document.querySelectorAll('#recog-chart-mode-tabs .pill-tab').forEach((el) => el.classList.remove('active'));
  if (btn) btn.classList.add('active');
  if (lastDashboardData) {
    renderActivityChart(lastDashboardData);
  }
}

function renderDashboardCharts(stats) {
  renderActivityChart(stats);
  renderCategoryChart(stats?.foods_by_category || []);
  renderUsersByDateChart(stats?.users_by_date || []);
  renderTopFoodsChart(stats?.top_recognized_foods || []);
}

function renderActivityChart(stats) {
  const ctx = document.getElementById('chart-activity');
  if (!ctx) return;
  if (charts.activity) charts.activity.destroy();

  const theme = getChartTheme();
  const isMonth = recogChartMode === 'month';
  const source = isMonth ? (stats?.recognitions_by_month || []) : (stats?.recognitions_by_date || []);
  const labels = source.map((d) => (isMonth ? d.month : d.date));
  const values = source.map((d) => d.count ?? 0);

  charts.activity = new Chart(ctx, {
    type: isMonth ? 'bar' : 'line',
    data: {
      labels,
      datasets: [{
        label: 'Lượt nhận dạng',
        data: values,
        borderColor: theme.primary,
        backgroundColor: isMonth ? theme.primary : theme.primaryFill,
        borderRadius: isMonth ? 8 : 0,
        fill: !isMonth,
        tension: 0.35,
        borderWidth: 2.5,
        pointBackgroundColor: theme.accent,
        pointBorderColor: theme.surfaceColor,
        pointBorderWidth: 2,
        pointRadius: 4.5,
      }],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: {
        y: { beginAtZero: true, ticks: { color: theme.textColor, precision: 0 }, grid: { color: theme.gridColor } },
        x: { ticks: { color: theme.textColor }, grid: { display: false } },
      },
    },
  });
}

function renderCategoryChart(categoryData) {
  const ctx = document.getElementById('chart-categories');
  if (!ctx) return;
  if (charts.categories) charts.categories.destroy();

  const theme = getChartTheme();
  charts.categories = new Chart(ctx, {
    type: 'doughnut',
    data: {
      labels: categoryData.map((d) => d.category),
      datasets: [{
        data: categoryData.map((d) => d.count ?? 0),
        backgroundColor: [theme.primary, '#3D8C60', '#6CC08D', theme.accent, theme.brown, theme.info],
        borderWidth: 2,
        borderColor: theme.surfaceColor,
      }],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      cutout: '62%',
      plugins: {
        legend: {
          position: 'bottom',
          labels: { color: theme.textColor, boxWidth: 11, padding: 12, font: { size: 11.5 } },
        },
      },
    },
  });
}

function renderUsersByDateChart(usersByDate) {
  const ctx = document.getElementById('chart-users-by-date');
  if (!ctx) return;
  if (charts.usersByDate) charts.usersByDate.destroy();

  const theme = getChartTheme();
  charts.usersByDate = new Chart(ctx, {
    type: 'bar',
    data: {
      labels: usersByDate.map((d) => d.date),
      datasets: [{
        label: 'Người dùng mới',
        data: usersByDate.map((d) => d.count ?? 0),
        backgroundColor: theme.info,
        borderRadius: 6,
      }],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: {
        y: { beginAtZero: true, ticks: { color: theme.textColor, precision: 0 }, grid: { color: theme.gridColor } },
        x: { ticks: { color: theme.textColor }, grid: { display: false } },
      },
    },
  });
}

function renderTopFoodsChart(topFoods) {
  const ctx = document.getElementById('chart-top-foods');
  if (!ctx) return;
  if (charts.topFoods) charts.topFoods.destroy();

  const theme = getChartTheme();
  const items = topFoods.slice(0, 6);
  charts.topFoods = new Chart(ctx, {
    type: 'bar',
    data: {
      labels: items.map((f) => f.name),
      datasets: [{
        label: 'Lượt nhận dạng',
        data: items.map((f) => f.recognition_count ?? 0),
        backgroundColor: theme.accent,
        borderRadius: 6,
      }],
    },
    options: {
      indexAxis: 'y',
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: {
        x: { beginAtZero: true, ticks: { color: theme.textColor, precision: 0 }, grid: { color: theme.gridColor } },
        y: { ticks: { color: theme.textColor }, grid: { display: false } },
      },
    },
  });
}

function renderTopFoodsTable(topFoods) {
  const tbody = document.getElementById('top-foods-tbody');
  if (!tbody) return;
  if (!topFoods.length) {
    renderTableEmpty('top-foods-tbody', 5, 'Chưa có dữ liệu nhận dạng món ăn', 'Các món được nhận dạng nhiều sẽ hiển thị tại đây.', 'fa-bowl-rice');
    return;
  }
  tbody.innerHTML = '';
  topFoods.forEach((f, idx) => {
    const tr = document.createElement('tr');
    tr.innerHTML = `
      <td><strong>#${idx + 1}</strong></td>
      <td><strong>${escapeHtml(f.name)}</strong></td>
      <td><code>${escapeHtml(f.label)}</code></td>
      <td><span class="badge badge-success">${f.recognition_count ?? 0} lượt</span></td>
      <td>${f.view_count ?? 0} lượt</td>
    `;
    tbody.appendChild(tr);
  });
}

function renderRecentActivity(activities) {
  const container = document.getElementById('recent-activity-list');
  if (!container) return;
  if (!activities.length) {
    container.innerHTML = renderEmptyBox('Chưa có hoạt động gần đây', 'Các sự kiện nhận dạng, người dùng mới và phản hồi sẽ xuất hiện tại đây.', 'fa-bolt');
    return;
  }
  const iconMap = {
    recognition: 'fa-camera',
    user: 'fa-user-plus',
    feedback: 'fa-comment-dots',
    admin: 'fa-shield-halved',
  };
  container.innerHTML = activities
    .map((act) => {
      const type = act.type || 'admin';
      const icon = iconMap[type] || 'fa-circle-info';
      return `
        <div class="activity-item">
          <div class="activity-icon ${escapeHtml(type)}"><i class="fas ${icon}"></i></div>
          <div class="activity-content">
            <div class="activity-title">${escapeHtml(act.title || 'Hoạt động')}</div>
            <div class="activity-sub">${escapeHtml(act.subtitle || '')}</div>
          </div>
          <div class="activity-time">${escapeHtml(act.created_at || '')}</div>
        </div>
      `;
    })
    .join('');
}

// ================= 2. FOODS CRUD (MODAL-BASED) =================
async function loadFoodsTable() {
  const tbody = document.getElementById('foods-table-body');
  if (!tbody) return;
  renderTableSkeleton('foods-table-body', 7, 5);

  try {
    const limit = localStorage.getItem('mekong_admin_limit') || '100';
    allFoodsData = await apiFetch(`/foods?limit=${limit}`);
    filterFoodsTable();
  } catch (err) {
    renderTableError('foods-table-body', 7, err.message, 'loadFoodsTable()');
  }
}

function filterFoodsTable() {
  const keyword = (document.getElementById('food-search-input')?.value || '').toLowerCase().trim();
  const catId = document.getElementById('food-cat-filter')?.value || '';
  const originFilter = document.getElementById('food-khmer-filter')?.value || '';

  const filtered = allFoodsData.filter((f) => {
    const matchKeyword =
      !keyword ||
      f.name.toLowerCase().includes(keyword) ||
      (f.khmer_name && f.khmer_name.toLowerCase().includes(keyword)) ||
      f.ai_class_label.toLowerCase().includes(keyword) ||
      (f.province_name && f.province_name.toLowerCase().includes(keyword));
    const matchCat = !catId || String(f.category_id) === String(catId);
    const matchOrigin =
      !originFilter ||
      (originFilter === 'khmer' && f.is_khmer_specialty) ||
      (originFilter === 'featured' && f.is_featured);
    return matchKeyword && matchCat && matchOrigin;
  });

  renderFoodsList(filtered);
}

function renderFoodsList(foods) {
  const tbody = document.getElementById('foods-table-body');
  const countLabel = document.getElementById('foods-count-label');
  if (countLabel) countLabel.textContent = foods.length;
  if (!tbody) return;

  if (!foods.length) {
    renderTableEmpty('foods-table-body', 7, 'Không có món ăn phù hợp', 'Thử thay đổi từ khóa hoặc bộ lọc danh mục.', 'fa-bowl-rice');
    return;
  }

  tbody.innerHTML = '';
  foods.forEach((f) => {
    const imgSrc = resolveMediaUrl(f.primary_image || `/uploads/foods/${f.slug}.jpg`);
    const tr = document.createElement('tr');
    tr.innerHTML = `
      <td><img src="${imgSrc}" class="thumb-sm" alt="${escapeHtml(f.name)}" onerror="this.src='assets/img/logo.png'"></td>
      <td>
        <strong>${escapeHtml(f.name)}</strong>
        ${f.khmer_name ? `<br><small class="text-muted">${escapeHtml(f.khmer_name)}</small>` : ''}
      </td>
      <td><code>${escapeHtml(f.ai_class_label)}</code></td>
      <td><span class="badge badge-secondary">${escapeHtml(f.category_name || '-')}</span></td>
      <td>${escapeHtml(f.province_name || '-')}</td>
      <td>
        <div class="action-group">
          ${f.is_khmer_specialty ? '<span class="badge badge-khmer">Khmer</span>' : ''}
          ${f.is_featured ? '<span class="badge badge-warning">Nổi bật</span>' : ''}
          ${!f.is_khmer_specialty && !f.is_featured ? '<span class="badge badge-secondary">Nam Bộ</span>' : ''}
        </div>
      </td>
      <td>
        <div class="action-group">
          <button class="btn-action btn-action-view" title="Xem chi tiết" onclick="viewFoodDetail(${f.id})"><i class="fas fa-eye"></i></button>
          <button class="btn-action btn-action-edit" title="Chỉnh sửa" onclick="editFood(${f.id})"><i class="fas fa-pen"></i></button>
          <button class="btn-action btn-action-delete" title="Xóa món" onclick="confirmDeleteFood(${f.id}, '${escapeHtml(f.name)}')"><i class="fas fa-trash"></i></button>
        </div>
      </td>
    `;
    tbody.appendChild(tr);
  });
}

function switchFoodModalTab(tabId, btn) {
  document.querySelectorAll('#food-modal-tabs .modal-tab-btn').forEach((b) => b.classList.remove('active'));
  if (btn) btn.classList.add('active');
  document.querySelectorAll('#form-food .modal-tab-pane').forEach((p) => p.classList.remove('active'));
  const target = document.getElementById(tabId);
  if (target) target.classList.add('active');
}

function previewFoodFileInput(input) {
  const file = input.files && input.files[0];
  if (!file) return;
  const reader = new FileReader();
  reader.onload = (e) => {
    document.getElementById('food-photo-preview').src = e.target.result;
  };
  reader.readAsDataURL(file);
}

async function openCreateFoodForm() {
  await ensureReferenceData();
  document.getElementById('edit-food-id').value = '';
  document.getElementById('form-food').reset();
  document.getElementById('food-photo-preview').src = 'assets/img/logo.png';
  document.getElementById('food-photo-file').value = '';
  document.getElementById('food-form-title').innerHTML = '<i class="fas fa-plus-circle text-primary"></i> Thêm Món Ăn Mới';
  document.getElementById('food-submit-btn').innerHTML = '<i class="fas fa-save"></i> Tạo Món Ăn';
  switchFoodModalTab('tab-basic', document.querySelector('#food-modal-tabs .modal-tab-btn'));
  openModal('modal-food-form');
}

function autoFillSlugIfCreating() {
  if (document.getElementById('edit-food-id').value) return;
  const slug = toSlug(document.getElementById('food-name').value);
  document.getElementById('food-slug').value = slug;
  document.getElementById('food-label').value = slug.replace(/-/g, '_');
}

async function editFood(id) {
  try {
    await ensureReferenceData();
    const f = await apiFetch(`/foods/${id}`);
    document.getElementById('edit-food-id').value = f.id;
    document.getElementById('food-form-title').innerHTML = `<i class="fas fa-pen text-primary"></i> Sửa Món: ${escapeHtml(f.name)}`;
    document.getElementById('food-submit-btn').innerHTML = '<i class="fas fa-save"></i> Lưu Thay Đổi';

    document.getElementById('food-name').value = f.name || '';
    document.getElementById('food-khmer').value = f.khmer_name || '';
    document.getElementById('food-slug').value = f.slug || '';
    document.getElementById('food-label').value = f.ai_class_label || '';
    document.getElementById('food-category').value = f.category_id || '';
    document.getElementById('food-province').value = f.province_id || '';
    document.getElementById('food-short').value = f.short_description || '';
    document.getElementById('food-desc').value = f.description || '';
    document.getElementById('food-flavor').value = f.flavor_profile || '';
    document.getElementById('food-price').value = f.price_range || '';
    document.getElementById('food-serving').value = f.serving_style || '';
    document.getElementById('food-origin').value = f.origin_history || '';
    document.getElementById('food-culture').value = f.cultural_significance || '';
    document.getElementById('food-cooking').value = f.cooking_guide || '';
    document.getElementById('food-is-khmer').checked = Boolean(f.is_khmer_specialty);
    document.getElementById('food-is-featured').checked = Boolean(f.is_featured);

    const imgUrl = resolveMediaUrl((f.images && f.images[0]?.image_url) || f.primary_image || `/uploads/foods/${f.slug}.jpg`);
    document.getElementById('food-photo-preview').src = imgUrl;
    document.getElementById('food-photo-file').value = '';

    switchFoodModalTab('tab-basic', document.querySelector('#food-modal-tabs .modal-tab-btn'));
    openModal('modal-food-form');
  } catch (err) {
    showToast(`Không tải được thông tin món ăn: ${err.message}`, 'error');
  }
}

async function handleSaveFood(event) {
  event.preventDefault();
  const editId = document.getElementById('edit-food-id').value;
  const submitBtn = document.getElementById('food-submit-btn');
  const payload = {
    name: document.getElementById('food-name').value.trim(),
    khmer_name: document.getElementById('food-khmer').value.trim() || null,
    slug: document.getElementById('food-slug').value.trim(),
    ai_class_label: document.getElementById('food-label').value.trim(),
    category_id: parseInt(document.getElementById('food-category').value, 10),
    province_id: parseInt(document.getElementById('food-province').value, 10),
    short_description: document.getElementById('food-short').value.trim(),
    description: document.getElementById('food-desc').value.trim(),
    flavor_profile: document.getElementById('food-flavor').value.trim() || null,
    price_range: document.getElementById('food-price').value.trim() || null,
    serving_style: document.getElementById('food-serving').value.trim() || null,
    origin_history: document.getElementById('food-origin').value.trim() || null,
    cultural_significance: document.getElementById('food-culture').value.trim() || null,
    cooking_guide: document.getElementById('food-cooking').value.trim() || null,
    is_khmer_specialty: document.getElementById('food-is-khmer').checked,
    is_featured: document.getElementById('food-is-featured').checked,
  };

  submitBtn.disabled = true;
  try {
    let savedFood;
    if (editId) {
      savedFood = await apiFetch(`/foods/${editId}`, { method: 'PUT', body: JSON.stringify(payload) });
    } else {
      savedFood = await apiFetch('/foods', { method: 'POST', body: JSON.stringify(payload) });
    }

    const fileInput = document.getElementById('food-photo-file');
    if (fileInput.files && fileInput.files[0] && savedFood && savedFood.id) {
      const fd = new FormData();
      fd.append('image', fileInput.files[0]);
      fd.append('caption', payload.name);
      fd.append('is_primary', 'true');
      await apiFetch(`/admin/foods/${savedFood.id}/image`, { method: 'POST', body: fd });
    }

    closeModal('modal-food-form');
    showToast(editId ? 'Đã cập nhật thông tin món ăn!' : 'Đã thêm món ăn mới thành công!');
    loadFoodsTable();
  } catch (err) {
    showToast(err.message, 'error');
  } finally {
    submitBtn.disabled = false;
  }
}

async function viewFoodDetail(id) {
  try {
    const f = await apiFetch(`/foods/${id}`);
    const imgUrl = resolveMediaUrl((f.images && f.images[0]?.image_url) || f.primary_image || `/uploads/foods/${f.slug}.jpg`);
    document.getElementById('modal-detail-title').textContent = f.name;
    document.getElementById('modal-detail-body').innerHTML = `
      <div style="display: flex; gap: 18px; flex-wrap: wrap; margin-bottom: 18px;">
        <img src="${imgUrl}" style="width: 150px; height: 150px; border-radius: 14px; object-fit: cover; border: 1px solid var(--border-color);" onerror="this.src='assets/img/logo.png'">
        <div style="flex: 1; min-width: 220px;">
          <h3 style="font-size: 18px; margin-bottom: 4px;">${escapeHtml(f.name)}</h3>
          ${f.khmer_name ? `<p style="color: var(--khmer-brown); font-weight: 600; margin-bottom: 8px;">Khmer: ${escapeHtml(f.khmer_name)}</p>` : ''}
          <div class="action-group" style="margin-bottom: 10px; flex-wrap: wrap;">
            <span class="badge badge-success">${escapeHtml(f.category_name || '-')}</span>
            <span class="badge badge-secondary">${escapeHtml(f.province_name || '-')}</span>
            ${f.price_range ? `<span class="badge badge-warning">${escapeHtml(f.price_range)}</span>` : ''}
          </div>
          <p style="font-size: 13px; color: var(--text-secondary);">${escapeHtml(f.short_description)}</p>
        </div>
      </div>
      <div class="info-box" style="margin-bottom: 12px;">
        <strong style="color: var(--primary-dark); font-size: 13px;">Nguồn gốc &amp; Ý nghĩa văn hóa</strong>
        <p style="font-size: 13px; margin-top: 6px; color: var(--text-secondary);">${escapeHtml(f.cultural_significance || f.origin_history || 'Đang cập nhật.')}</p>
      </div>
      <div class="info-box">
        <strong style="color: var(--primary-dark); font-size: 13px;">Hướng dẫn chế biến</strong>
        <p style="font-size: 13px; margin-top: 6px; white-space: pre-line; color: var(--text-secondary);">${escapeHtml(f.cooking_guide || 'Đang cập nhật.')}</p>
      </div>
    `;
    openModal('modal-detail');
  } catch (e) {
    showToast(`Không tải được chi tiết: ${e.message}`, 'error');
  }
}

function confirmDeleteFood(id, name) {
  openConfirmModal({
    title: 'Xóa món ăn?',
    message: `Bạn có chắc chắn muốn xóa "${name}" khỏi cơ sở dữ liệu? Hành động này không thể hoàn tác.`,
    okText: 'Xóa món ăn',
    onConfirm: async () => {
      await apiFetch(`/foods/${id}`, { method: 'DELETE' });
      showToast(`Đã xóa món "${name}".`);
      await loadFoodsTable();
    },
  });
}

// ================= 3. CATEGORIES CRUD =================
async function loadCategoriesTable() {
  const tbody = document.getElementById('categories-tbody');
  if (!tbody) return;
  renderTableSkeleton('categories-tbody', 7, 4);
  try {
    const cats = await apiFetch('/categories');
    categoriesCache = cats;
    if (!cats.length) {
      renderTableEmpty('categories-tbody', 7, 'Chưa có danh mục nào', '', 'fa-layer-group');
      return;
    }
    tbody.innerHTML = '';
    cats.forEach((c) => {
      const faIcon = CATEGORY_FA_ICONS[c.icon] || 'fa-utensils';
      tbody.innerHTML += `
        <tr>
          <td><strong>#${c.id}</strong></td>
          <td><span class="badge badge-success"><i class="fas ${faIcon}"></i></span></td>
          <td><strong>${escapeHtml(c.name)}</strong></td>
          <td><code>${escapeHtml(c.slug)}</code></td>
          <td><small class="text-muted">${escapeHtml(c.description || '-')}</small></td>
          <td><span class="badge badge-success">${c.foods_count} món</span></td>
          <td>
            <div class="action-group">
              <button class="btn-action btn-action-edit" title="Sửa danh mục" onclick="openCategoryModal(${c.id})"><i class="fas fa-pen"></i></button>
              <button class="btn-action btn-action-delete" title="Xóa danh mục" onclick="confirmDeleteCategory(${c.id}, '${escapeHtml(c.name)}')"><i class="fas fa-trash"></i></button>
            </div>
          </td>
        </tr>
      `;
    });
  } catch (e) {
    renderTableError('categories-tbody', 7, e.message, 'loadCategoriesTable()');
  }
}

function autoFillCatSlug() {
  if (document.getElementById('edit-cat-id').value) return;
  document.getElementById('cat-slug').value = toSlug(document.getElementById('cat-name').value);
}

function openCategoryModal(catId = null) {
  const idInput = document.getElementById('edit-cat-id');
  const titleEl = document.getElementById('cat-modal-title');
  const btnEl = document.getElementById('cat-submit-btn');

  if (catId) {
    const cat = categoriesCache.find((c) => c.id === catId);
    if (!cat) return;
    idInput.value = cat.id;
    titleEl.textContent = `Chỉnh Sửa Danh Mục #${cat.id}`;
    btnEl.textContent = 'Cập Nhật Danh Mục';
    document.getElementById('cat-name').value = cat.name || '';
    document.getElementById('cat-slug').value = cat.slug || '';
    document.getElementById('cat-icon').value = cat.icon || 'restaurant';
    document.getElementById('cat-desc').value = cat.description || '';
  } else {
    idInput.value = '';
    titleEl.textContent = 'Thêm Danh Mục Mới';
    btnEl.textContent = 'Tạo Danh Mục';
    document.getElementById('cat-name').value = '';
    document.getElementById('cat-slug').value = '';
    document.getElementById('cat-icon').value = 'restaurant';
    document.getElementById('cat-desc').value = '';
  }
  openModal('modal-category-form');
}

async function handleSaveCategory(event) {
  event.preventDefault();
  const editId = document.getElementById('edit-cat-id').value;
  const payload = {
    name: document.getElementById('cat-name').value.trim(),
    slug: document.getElementById('cat-slug').value.trim(),
    icon: document.getElementById('cat-icon').value || 'restaurant',
    description: document.getElementById('cat-desc').value.trim() || null,
  };
  try {
    if (editId) {
      await apiFetch(`/categories/${editId}`, { method: 'PUT', body: JSON.stringify(payload) });
      showToast('Đã cập nhật danh mục!');
    } else {
      await apiFetch('/categories', { method: 'POST', body: JSON.stringify(payload) });
      showToast('Đã thêm danh mục mới!');
    }
    closeModal('modal-category-form');
    await ensureReferenceData();
    loadCategoriesTable();
  } catch (e) {
    showToast(e.message, 'error');
  }
}

function confirmDeleteCategory(id, name) {
  openConfirmModal({
    title: 'Xóa danh mục?',
    message: `Bạn muốn xóa danh mục "${name}"? Hệ thống chỉ cho phép xóa khi danh mục không còn món ăn nào.`,
    okText: 'Xóa danh mục',
    onConfirm: async () => {
      try {
        await apiFetch(`/categories/${id}`, { method: 'DELETE' });
        showToast(`Đã xóa danh mục "${name}".`);
        await ensureReferenceData();
        loadCategoriesTable();
      } catch (e) {
        showToast(e.message, 'error');
      }
    },
  });
}

// ================= 4. PROVINCES =================
async function loadProvincesTable() {
  const tbody = document.getElementById('provinces-tbody');
  if (!tbody) return;
  renderTableSkeleton('provinces-tbody', 7, 5);
  try {
    const provs = await apiFetch('/provinces');
    provincesCache = provs;
    if (!provs.length) {
      renderTableEmpty('provinces-tbody', 7, 'Chưa có dữ liệu tỉnh thành', '', 'fa-map-marked-alt');
      return;
    }
    tbody.innerHTML = '';
    provs.forEach((p) => {
      const imgUrl = resolveMediaUrl(`/uploads/provinces/${p.slug}.jpg`);
      tbody.innerHTML += `
        <tr>
          <td><strong>#${p.id}</strong></td>
          <td><img src="${imgUrl}" class="thumb-sm" alt="${escapeHtml(p.name)}" onerror="this.src='assets/img/logo.png'"></td>
          <td><strong>${escapeHtml(p.name)}</strong></td>
          <td>${escapeHtml(p.region)}</td>
          <td><small class="text-muted">${escapeHtml(p.specialty_overview || '-')}</small></td>
          <td><span class="badge badge-warning">${p.foods_count} đặc sản</span></td>
          <td>
            <button class="btn-action btn-action-edit" title="Chỉnh sửa thông tin tỉnh" onclick="openProvinceModal(${p.id})"><i class="fas fa-pen"></i></button>
          </td>
        </tr>
      `;
    });
  } catch (e) {
    renderTableError('provinces-tbody', 7, e.message, 'loadProvincesTable()');
  }
}

function openProvinceModal(id) {
  const p = provincesCache.find((item) => item.id === id);
  if (!p) return;
  document.getElementById('edit-prov-id').value = p.id;
  document.getElementById('prov-name').value = p.name || '';
  document.getElementById('prov-region').value = p.region || 'Đồng bằng sông Cửu Long';
  document.getElementById('prov-overview').value = p.specialty_overview || '';
  openModal('modal-province-form');
}

async function handleSaveProvince(event) {
  event.preventDefault();
  const id = document.getElementById('edit-prov-id').value;
  const payload = {
    name: document.getElementById('prov-name').value.trim(),
    region: document.getElementById('prov-region').value.trim(),
    specialty_overview: document.getElementById('prov-overview').value.trim(),
  };
  try {
    await apiFetch(`/admin/provinces/${id}`, { method: 'PUT', body: JSON.stringify(payload) });
    closeModal('modal-province-form');
    showToast('Đã cập nhật thông tin tỉnh thành!');
    await ensureReferenceData();
    loadProvincesTable();
  } catch (e) {
    showToast(e.message, 'error');
  }
}

// ================= 5. IMAGES LIBRARY (WITH UPLOAD & DELETE) =================
async function loadImagesGallery() {
  const grid = document.getElementById('images-gallery');
  if (!grid) return;
  grid.innerHTML = '<p class="text-muted">Đang tải thư viện hình ảnh...</p>';
  try {
    allImagesData = await apiFetch('/admin/images');
    renderImagesGallery();
  } catch (e) {
    grid.innerHTML = `<p class="text-danger">${escapeHtml(e.message)}</p>`;
  }
}

function setImageGroupFilter(group, btn) {
  currentImageGroup = group;
  document.querySelectorAll('#images-filter-tabs .pill-tab').forEach((el) => el.classList.remove('active'));
  if (btn) btn.classList.add('active');
  renderImagesGallery();
}

function renderImagesGallery() {
  const grid = document.getElementById('images-gallery');
  const countEl = document.getElementById('images-count-label');
  const keyword = (document.getElementById('image-search-input')?.value || '').toLowerCase().trim();

  const filtered = allImagesData.filter((item) => {
    const matchGroup = currentImageGroup === 'all' || item.group === currentImageGroup;
    const matchSearch =
      !keyword ||
      item.title.toLowerCase().includes(keyword) ||
      item.subtitle.toLowerCase().includes(keyword);
    return matchGroup && matchSearch;
  });

  if (countEl) countEl.textContent = filtered.length;
  if (!filtered.length) {
    grid.innerHTML = '<p class="text-muted">Không có hình ảnh phù hợp.</p>';
    return;
  }

  grid.innerHTML = filtered
    .map((item) => {
      const fullUrl = resolveMediaUrl(item.image_url);
      const isFoodImg = item.group === 'food' && typeof item.id === 'number';
      return `
        <div class="gallery-item" onclick="openImagePreview('${escapeHtml(fullUrl)}', '${escapeHtml(item.title)}', '${escapeHtml(item.subtitle)}')">
          ${item.is_primary ? '<span class="badge badge-success gallery-badge-left">Ảnh chính</span>' : ''}
          ${
            isFoodImg
              ? `<div class="gallery-item-actions" onclick="event.stopPropagation()">
                   <button class="btn-action btn-action-delete" title="Xóa ảnh" onclick="confirmDeleteImage(${item.id}, '${escapeHtml(item.title)}')"><i class="fas fa-trash"></i></button>
                 </div>`
              : ''
          }
          <img src="${fullUrl}" alt="${escapeHtml(item.title)}" onerror="this.src='assets/img/logo.png'">
          <div class="gallery-item-body">
            <div class="gallery-item-title">${escapeHtml(item.title)}</div>
            <div class="gallery-item-sub">${escapeHtml(item.subtitle)}</div>
          </div>
        </div>
      `;
    })
    .join('');
}

async function openUploadImageModal() {
  if (!allFoodsData.length) {
    allFoodsData = await apiFetch('/foods?limit=100');
  }
  const select = document.getElementById('upload-food-select');
  select.innerHTML = allFoodsData.map((f) => `<option value="${f.id}">${escapeHtml(f.name)}</option>`).join('');
  document.getElementById('upload-image-file').value = '';
  document.getElementById('upload-image-caption').value = '';
  openModal('modal-upload-image');
}

async function handleUploadImageFromGallery(event) {
  event.preventDefault();
  const foodId = document.getElementById('upload-food-select').value;
  const file = document.getElementById('upload-image-file').files[0];
  const caption = document.getElementById('upload-image-caption').value.trim();
  const isPrimary = document.getElementById('upload-is-primary').checked;
  if (!file) return;

  const btn = document.getElementById('upload-img-btn');
  btn.disabled = true;
  try {
    const fd = new FormData();
    fd.append('image', file);
    if (caption) fd.append('caption', caption);
    fd.append('is_primary', isPrimary ? 'true' : 'false');
    await apiFetch(`/admin/foods/${foodId}/image`, { method: 'POST', body: fd });
    closeModal('modal-upload-image');
    showToast('Đã tải ảnh món ăn lên thư viện!');
    loadImagesGallery();
  } catch (e) {
    showToast(e.message, 'error');
  } finally {
    btn.disabled = false;
  }
}

function confirmDeleteImage(imageId, foodTitle) {
  openConfirmModal({
    title: 'Xóa ảnh món ăn?',
    message: `Bạn có chắc muốn xóa ảnh của "${foodTitle}" khỏi thư viện?`,
    okText: 'Xóa ảnh',
    onConfirm: async () => {
      await apiFetch(`/admin/images/${imageId}`, { method: 'DELETE' });
      showToast('Đã xóa ảnh khỏi thư viện!');
      await loadImagesGallery();
    },
  });
}

function openImagePreview(url, title, subtitle) {
  document.getElementById('modal-detail-title').textContent = title;
  document.getElementById('modal-detail-body').innerHTML = `
    <div style="text-align: center;">
      <img src="${url}" style="max-width: 100%; max-height: 62vh; border-radius: 14px; object-fit: contain; border: 1px solid var(--border-color);">
      <p class="text-muted" style="margin-top: 10px; font-size: 13px;">${escapeHtml(subtitle)}</p>
    </div>
  `;
  openModal('modal-detail');
}

// ================= 6. INGREDIENTS CRUD =================
async function loadIngredientsTable() {
  const tbody = document.getElementById('ingredients-tbody');
  if (!tbody) return;
  tbody.innerHTML = '<tr><td colspan="6" class="text-center">Đang tải danh sách nguyên liệu...</td></tr>';
  try {
    allIngredientsData = await apiFetch('/admin/ingredients');
    const typeSelect = document.getElementById('ingredient-type-filter');
    if (typeSelect) {
      const prev = typeSelect.value;
      const types = [...new Set(allIngredientsData.map((i) => i.type).filter(Boolean))];
      typeSelect.innerHTML = '<option value="">Tất cả nhóm nguyên liệu</option>';
      types.forEach((t) => {
        typeSelect.innerHTML += `<option value="${escapeHtml(t)}">${escapeHtml(t)}</option>`;
      });
      typeSelect.value = prev;
    }
    filterIngredientsTable();
  } catch (e) {
    tbody.innerHTML = `<tr><td colspan="6" class="text-danger text-center">${escapeHtml(e.message)}</td></tr>`;
  }
}

function filterIngredientsTable() {
  const tbody = document.getElementById('ingredients-tbody');
  const countEl = document.getElementById('ingredients-count-label');
  const keyword = (document.getElementById('ingredient-search-input')?.value || '').toLowerCase().trim();
  const typeFilter = document.getElementById('ingredient-type-filter')?.value || '';

  const filtered = allIngredientsData.filter((i) => {
    const matchKey = !keyword || i.name.toLowerCase().includes(keyword) || i.description.toLowerCase().includes(keyword);
    const matchType = !typeFilter || i.type === typeFilter;
    return matchKey && matchType;
  });

  if (countEl) countEl.textContent = filtered.length;
  tbody.innerHTML = filtered.length
    ? filtered
        .map(
          (i) => `
      <tr>
        <td><strong>#${i.id}</strong></td>
        <td><strong>${escapeHtml(i.name)}</strong></td>
        <td><span class="badge badge-secondary">${escapeHtml(i.type)}</span></td>
        <td><small class="text-muted">${escapeHtml(i.description || '-')}</small></td>
        <td><span class="badge badge-success">${i.foods_count} món</span></td>
        <td>
          <div class="action-group">
            <button class="btn-action btn-action-edit" title="Sửa nguyên liệu" onclick="openIngredientModal(${i.id})"><i class="fas fa-pen"></i></button>
            <button class="btn-action btn-action-delete" title="Xóa nguyên liệu" onclick="confirmDeleteIngredient(${i.id}, '${escapeHtml(i.name)}')"><i class="fas fa-trash"></i></button>
          </div>
        </td>
      </tr>`
        )
        .join('')
    : '<tr><td colspan="6" class="text-center text-muted">Không có nguyên liệu phù hợp.</td></tr>';
}

function openIngredientModal(id = null) {
  const editInput = document.getElementById('edit-ing-id');
  const titleEl = document.getElementById('ing-modal-title');
  const btnEl = document.getElementById('ing-submit-btn');

  if (id) {
    const ing = allIngredientsData.find((i) => i.id === id);
    if (!ing) return;
    editInput.value = ing.id;
    titleEl.textContent = `Sửa Nguyên Liệu: ${ing.name}`;
    btnEl.textContent = 'Cập Nhật Nguyên Liệu';
    document.getElementById('ing-name').value = ing.name || '';
    document.getElementById('ing-type').value = ing.type || 'Khác';
    document.getElementById('ing-desc').value = ing.description || '';
  } else {
    editInput.value = '';
    titleEl.textContent = 'Thêm Nguyên Liệu Mới';
    btnEl.textContent = 'Tạo Nguyên Liệu';
    document.getElementById('ing-name').value = '';
    document.getElementById('ing-type').value = 'Gia vị & Nước chấm';
    document.getElementById('ing-desc').value = '';
  }
  openModal('modal-ingredient-form');
}

async function handleSaveIngredient(event) {
  event.preventDefault();
  const editId = document.getElementById('edit-ing-id').value;
  const payload = {
    name: document.getElementById('ing-name').value.trim(),
    type: document.getElementById('ing-type').value,
    description: document.getElementById('ing-desc').value.trim() || null,
  };
  try {
    if (editId) {
      await apiFetch(`/admin/ingredients/${editId}`, { method: 'PUT', body: JSON.stringify(payload) });
      showToast('Đã cập nhật nguyên liệu!');
    } else {
      await apiFetch('/admin/ingredients', { method: 'POST', body: JSON.stringify(payload) });
      showToast('Đã thêm nguyên liệu mới!');
    }
    closeModal('modal-ingredient-form');
    loadIngredientsTable();
  } catch (e) {
    showToast(e.message, 'error');
  }
}

function confirmDeleteIngredient(id, name) {
  openConfirmModal({
    title: 'Xóa nguyên liệu?',
    message: `Bạn có chắc muốn xóa nguyên liệu "${name}"?`,
    okText: 'Xóa nguyên liệu',
    onConfirm: async () => {
      await apiFetch(`/admin/ingredients/${id}`, { method: 'DELETE' });
      showToast(`Đã xóa nguyên liệu "${name}".`);
      await loadIngredientsTable();
    },
  });
}

// ================= 7. RECOGNITION LOGS & AI =================
function setRecogStatusFilter(statusVal, btn) {
  currentRecogStatus = statusVal;
  document.querySelectorAll('#recog-status-tabs .pill-tab').forEach((el) => el.classList.remove('active'));
  if (btn) btn.classList.add('active');
  loadRecognitionsTable();
}

const debouncedLoadRecognitions = debounce(() => loadRecognitionsTable(), 320);

function parseConfidencePct(log) {
  if (typeof log.confidence_value === 'number' && !Number.isNaN(log.confidence_value)) {
    const val = log.confidence_value <= 1 ? log.confidence_value * 100 : log.confidence_value;
    return Math.max(0, Math.min(100, val));
  }
  const parsed = parseFloat(String(log.confidence_score || '0').replace('%', ''));
  return Number.isNaN(parsed) ? 0 : Math.max(0, Math.min(100, parsed));
}

async function loadRecognitionsTable() {
  const tbody = document.getElementById('recognitions-tbody');
  const countEl = document.getElementById('recognitions-count-label');
  if (!tbody) return;
  renderTableSkeleton('recognitions-tbody', 9, 5);

  const keyword = (document.getElementById('recog-search-input')?.value || '').trim();
  const params = new URLSearchParams();
  if (currentRecogStatus) params.set('status_filter', currentRecogStatus);
  if (keyword) params.set('q', keyword);
  const qs = params.toString() ? `?${params.toString()}` : '';

  try {
    const [statsRes, logs] = await Promise.all([
      apiFetch('/admin/recognitions/stats').catch(() => null),
      apiFetch(`/admin/recognitions${qs}`),
    ]);

    if (statsRes) {
      const total = statsRes.total ?? 0;
      const success = statsRes.success ?? 0;
      const lowAndInvalid = (statsRes.low_confidence ?? 0) + (statsRes.invalid ?? 0);
      const avgConf = statsRes.avg_confidence ?? 0;
      const avgMs = statsRes.avg_inference_ms ?? 0;
      const elTotal = document.getElementById('recog-stat-total');
      const elSuccess = document.getElementById('recog-stat-success');
      const elLow = document.getElementById('recog-stat-low');
      const elAvg = document.getElementById('recog-stat-avg');
      if (elTotal) elTotal.textContent = total.toLocaleString('vi-VN');
      if (elSuccess) elSuccess.textContent = success.toLocaleString('vi-VN');
      if (elLow) elLow.textContent = lowAndInvalid.toLocaleString('vi-VN');
      if (elAvg) elAvg.textContent = `${avgConf}% · ${avgMs}ms`;
    }

    if (countEl) countEl.textContent = logs.length;

    if (!logs.length) {
      renderTableEmpty('recognitions-tbody', 9, 'Không có bản ghi nhận dạng', 'Chưa có lượt nhận dạng phù hợp với bộ lọc hiện tại.', 'fa-camera-retro');
      return;
    }

    tbody.innerHTML = logs
      .map((l) => {
        const imgUrl = resolveMediaUrl(l.image_url);
        const pct = parseConfidencePct(l);
        let statusBadge = '<span class="badge badge-warning">Tin cậy thấp</span>';
        let fillClass = 'low';
        if (l.status === 'SUCCESS') {
          statusBadge = '<span class="badge badge-success">Thành công</span>';
          fillClass = '';
        } else if (l.status === 'INVALID') {
          statusBadge = '<span class="badge badge-danger">Không hợp lệ</span>';
          fillClass = 'invalid';
        }

        const topPreds = Array.isArray(l.top_predictions) ? l.top_predictions : [];
        const topPredsHtml = topPreds.length
          ? `<div class="pred-pills">${topPreds
              .slice(0, 3)
              .map((p) => `<span class="pred-pill">#${p.rank ?? ''} ${escapeHtml(p.name || '')} (${escapeHtml(p.percentage || '')})</span>`)
              .join('')}</div>`
          : '';

        const latencyText =
          l.latency_ms ||
          (l.inference_time_ms !== null && l.inference_time_ms !== undefined ? `${l.inference_time_ms}ms` : '—');

        return `
          <tr>
            <td><strong>#${l.id}</strong></td>
            <td><img src="${imgUrl}" class="thumb-sm" style="cursor:pointer;" onclick="openImagePreview('${escapeHtml(imgUrl)}', '${escapeHtml(l.predicted_food)}', 'Độ tin cậy: ${escapeHtml(l.confidence_score)}')" onerror="this.src='assets/img/logo.png'"></td>
            <td>${escapeHtml(l.user_name || 'Khách')}</td>
            <td>
              <strong>${escapeHtml(l.predicted_food)}</strong>
              ${topPredsHtml}
            </td>
            <td>
              <div class="confidence-wrap">
                <div class="confidence-label">
                  <span>${escapeHtml(l.confidence_score || `${pct.toFixed(1)}%`)}</span>
                </div>
                <div class="confidence-bar">
                  <div class="confidence-fill ${fillClass}" style="width: ${pct.toFixed(1)}%;"></div>
                </div>
              </div>
            </td>
            <td><code>${escapeHtml(latencyText)}</code></td>
            <td>${statusBadge}</td>
            <td><small class="text-muted">${escapeHtml(l.created_at)}</small></td>
            <td>
              <div class="action-group">
                <button class="btn-action btn-action-view" title="Xem ảnh quét" onclick="openImagePreview('${escapeHtml(imgUrl)}', '${escapeHtml(l.predicted_food)}', 'Độ tin cậy: ${escapeHtml(l.confidence_score)}')"><i class="fas fa-eye"></i></button>
                <button class="btn-action btn-action-delete" title="Xóa bản ghi" onclick="confirmDeleteRecog(${l.id}, '${escapeHtml(l.predicted_food)}')"><i class="fas fa-trash"></i></button>
              </div>
            </td>
          </tr>
        `;
      })
      .join('');
  } catch (e) {
    renderTableError('recognitions-tbody', 9, e.message, 'loadRecognitionsTable()');
  }
}

function confirmDeleteRecog(id, foodName) {
  openConfirmModal({
    title: 'Xóa nhật ký nhận dạng?',
    message: `Xóa bản ghi nhận dạng #${id} (${foodName})?`,
    okText: 'Xóa bản ghi',
    onConfirm: async () => {
      await apiFetch(`/admin/recognitions/${id}`, { method: 'DELETE' });
      showToast(`Đã xóa bản ghi #${id}.`);
      await loadRecognitionsTable();
    },
  });
}

async function loadAIModelsTable() {
  const tbody = document.getElementById('ai-models-tbody');
  if (!tbody) return;
  try {
    const models = await apiFetch('/admin/ai-models');
    tbody.innerHTML = models
      .map(
        (m) => `
      <tr>
        <td><strong>${escapeHtml(m.model_name)}</strong></td>
        <td><span class="badge badge-secondary">${escapeHtml(m.architecture)}</span></td>
        <td><code>${escapeHtml(m.version)}</code></td>
        <td><strong>${(m.accuracy_top1 * 100).toFixed(1)}%</strong></td>
        <td>${(m.accuracy_top3 * 100).toFixed(1)}%</td>
        <td>${m.size_mb} MB</td>
        <td>
          ${
            m.is_active
              ? '<span class="badge badge-success"><i class="fas fa-check-circle"></i> Đang hoạt động</span>'
              : `<button class="btn btn-outline btn-sm" onclick="activateModel(${m.id})">Kích hoạt</button>`
          }
        </td>
      </tr>`
      )
      .join('');
  } catch (e) {
    showToast(e.message, 'error');
  }
}

async function activateModel(modelId) {
  try {
    const data = await apiFetch(`/admin/ai-models/${modelId}/activate`, { method: 'POST' });
    showToast(data.message);
    loadAIModelsTable();
  } catch (e) {
    showToast(e.message, 'error');
  }
}

function loadAIEvaluation() {
  const ctxAcc = document.getElementById('chart-eval-accuracy');
  const ctxLat = document.getElementById('chart-eval-latency');
  if (!ctxAcc || !ctxLat) return;
  if (charts.evalAcc) charts.evalAcc.destroy();
  if (charts.evalLat) charts.evalLat.destroy();

  const theme = getChartTheme();
  const models = ['MobileNetV3-Small', 'ResNet-18', 'EfficientNet-B0'];
  charts.evalAcc = new Chart(ctxAcc, {
    type: 'bar',
    data: {
      labels: models,
      datasets: [
        { label: 'Top-1 (%)', data: [99.2, 93.1, 95.1], backgroundColor: theme.primary, borderRadius: 6 },
        { label: 'Top-3 (%)', data: [100.0, 97.8, 98.9], backgroundColor: theme.accent, borderRadius: 6 },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { labels: { color: theme.textColor } } },
      scales: {
        y: { min: 80, max: 100, ticks: { color: theme.textColor }, grid: { color: theme.gridColor } },
        x: { ticks: { color: theme.textColor }, grid: { display: false } },
      },
    },
  });

  charts.evalLat = new Chart(ctxLat, {
    type: 'bar',
    data: {
      labels: models,
      datasets: [
        { label: 'Độ trễ CPU (ms)', data: [9.37, 21.38, 23.72], backgroundColor: theme.info, borderRadius: 6 },
        { label: 'Dung lượng (MB)', data: [5.89, 42.68, 15.41], backgroundColor: theme.brown, borderRadius: 6 },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { labels: { color: theme.textColor } } },
      scales: {
        y: { beginAtZero: true, ticks: { color: theme.textColor }, grid: { color: theme.gridColor } },
        x: { ticks: { color: theme.textColor }, grid: { display: false } },
      },
    },
  });
}

// ================= 8. REPORTS, USERS, FEEDBACKS, SETTINGS, PROFILE =================
async function loadReportsView() {
  try {
    const [stats, cats, provs, foods, healthRes] = await Promise.all([
      apiFetch('/admin/dashboard'),
      apiFetch('/categories'),
      apiFetch('/provinces'),
      apiFetch('/foods?limit=100'),
      fetch(`${API_ORIGIN}/health`).then((r) => r.json()).catch(() => ({ status: 'offline' })),
    ]);
    allFoodsData = foods;
    document.getElementById('rep-total-foods').textContent = stats.total_foods;
    document.getElementById('rep-khmer-foods').textContent = foods.filter((f) => f.is_khmer_specialty).length;
    document.getElementById('rep-total-cats').textContent = cats.length;
    document.getElementById('rep-total-provs').textContent = provs.length;
    document.getElementById('rep-total-users').textContent = stats.total_users;
    document.getElementById('rep-total-recog').textContent = stats.total_recognitions;
    document.getElementById('rep-server-status').textContent =
      healthRes.status === 'healthy' ? 'Hoạt động ổn định (Healthy)' : 'Không phản hồi';
  } catch (e) {
    showToast(e.message, 'error');
  }
}

async function exportFoodsCsv() {
  try {
    const foods = allFoodsData.length ? allFoodsData : await apiFetch('/foods?limit=100');
    const header = ['ID', 'Ten mon', 'Ten Khmer', 'Nhan AI', 'Danh muc', 'Tinh thanh', 'Gia tham khao', 'Luot xem', 'Luot nhan dang'];
    const rows = foods.map((f) => [
      f.id,
      `"${(f.name || '').replace(/"/g, '""')}"`,
      `"${(f.khmer_name || '').replace(/"/g, '""')}"`,
      f.ai_class_label,
      `"${(f.category_name || '').replace(/"/g, '""')}"`,
      `"${(f.province_name || '').replace(/"/g, '""')}"`,
      `"${(f.price_range || '').replace(/"/g, '""')}"`,
      f.view_count,
      f.recognition_count,
    ]);
    const csv = '\uFEFF' + [header.join(','), ...rows.map((r) => r.join(','))].join('\n');
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const link = document.createElement('a');
    link.href = URL.createObjectURL(blob);
    link.download = 'danh_sach_mon_an_mekong.csv';
    link.click();
    showToast('Đã xuất file CSV danh sách món ăn!');
  } catch (e) {
    showToast(e.message, 'error');
  }
}

const debouncedLoadUsers = debounce(() => loadUsersTable(), 320);

async function loadUsersTable() {
  const tbody = document.getElementById('users-tbody');
  const countEl = document.getElementById('users-count-label');
  if (!tbody) return;
  renderTableSkeleton('users-tbody', 8, 5);

  const q = (document.getElementById('user-search-input')?.value || '').trim();
  const role = document.getElementById('user-role-filter')?.value || '';
  const status = document.getElementById('user-status-filter')?.value || '';

  const params = new URLSearchParams({ skip: '0', limit: '50' });
  if (q) params.set('q', q);
  if (role) params.set('role', role);
  if (status) params.set('status', status);

  try {
    allUsersData = await apiFetch(`/admin/users?${params.toString()}`);
    if (countEl) countEl.textContent = allUsersData.length;

    if (!allUsersData.length) {
      renderTableEmpty('users-tbody', 8, 'Không tìm thấy người dùng', 'Thử thay đổi từ khóa, vai trò hoặc trạng thái lọc.', 'fa-users');
      return;
    }

    tbody.innerHTML = allUsersData
      .map(
        (u) => `
      <tr>
        <td><strong>#${u.id}</strong></td>
        <td><strong>${escapeHtml(u.full_name)}</strong></td>
        <td>
          <div>${escapeHtml(u.email)}</div>
          ${u.phone ? `<small class="text-muted"><i class="fas fa-phone"></i> ${escapeHtml(u.phone)}</small>` : ''}
        </td>
        <td><span class="badge ${u.role === 'admin' ? 'badge-warning' : 'badge-secondary'}">${escapeHtml(u.role)}</span></td>
        <td>
          <small class="text-muted">${u.recognitions_count ?? 0} quét · ${u.favorites_count ?? 0} thích</small>
        </td>
        <td><span class="badge ${u.is_active ? 'badge-success' : 'badge-danger'}">${u.is_active ? 'Đang hoạt động' : 'Đã khóa'}</span></td>
        <td><small class="text-muted">${escapeHtml(u.created_at)}</small></td>
        <td>
          <div class="action-group">
            <button class="btn-action btn-action-view" title="Xem chi tiết" onclick="openUserDrawer(${u.id})"><i class="fas fa-eye"></i></button>
            <button class="btn-action btn-action-edit" title="Chỉnh sửa" onclick="openUserEditModal(${u.id})"><i class="fas fa-pen"></i></button>
            <button class="btn btn-outline btn-sm" onclick="confirmToggleUser(${u.id}, '${escapeHtml(u.full_name)}', ${u.is_active})">
              <i class="fas ${u.is_active ? 'fa-lock' : 'fa-unlock'}"></i> ${u.is_active ? 'Khóa' : 'Mở khóa'}
            </button>
          </div>
        </td>
      </tr>`
      )
      .join('');
  } catch (e) {
    renderTableError('users-tbody', 8, e.message, 'loadUsersTable()');
  }
}

async function openUserDrawer(userId) {
  const drawer = document.getElementById('user-detail-drawer');
  const backdrop = document.getElementById('user-drawer-backdrop');
  const body = document.getElementById('user-drawer-body');
  const titleEl = document.getElementById('user-drawer-title');
  if (!drawer || !backdrop || !body) return;

  titleEl.textContent = `Hồ Sơ Người Dùng #${userId}`;
  body.innerHTML = `
    <div class="skeleton skeleton-line medium" style="height: 24px; margin-bottom: 12px;"></div>
    <div class="skeleton skeleton-line" style="height: 60px; margin-bottom: 16px;"></div>
    <div class="skeleton skeleton-line" style="height: 120px;"></div>
  `;
  drawer.classList.add('open');
  backdrop.classList.add('open');
  drawer.setAttribute('aria-hidden', 'false');

  try {
    const u = await apiFetch(`/admin/users/${userId}`);
    titleEl.textContent = u.full_name || `Người dùng #${userId}`;
    const recent = Array.isArray(u.recent_recognitions) ? u.recent_recognitions : [];

    body.innerHTML = `
      <div style="display:flex; align-items:center; gap:14px; margin-bottom:16px;">
        <div class="avatar-circle" style="width:48px; height:48px; font-size:18px;">
          ${escapeHtml((u.full_name || 'U').trim().charAt(0).toUpperCase())}
        </div>
        <div style="min-width:0; flex:1;">
          <h4 style="font-size:16px; font-weight:800;">${escapeHtml(u.full_name)}</h4>
          <p class="text-muted" style="font-size:12.5px; word-break:break-all;">${escapeHtml(u.email)}</p>
          <div class="action-group" style="margin-top:6px;">
            <span class="badge ${u.role === 'admin' ? 'badge-warning' : 'badge-secondary'}">${escapeHtml(u.role)}</span>
            <span class="badge ${u.is_active ? 'badge-success' : 'badge-danger'}">${u.is_active ? 'Đang hoạt động' : 'Đã khóa'}</span>
          </div>
        </div>
      </div>

      <div class="info-box" style="margin-bottom:14px;">
        <div class="info-list-row"><span>Số điện thoại</span><strong>${escapeHtml(u.phone || 'Chưa cập nhật')}</strong></div>
        <div class="info-list-row"><span>Ngày tạo</span><strong>${escapeHtml(u.created_at || '-')}</strong></div>
        <div class="info-list-row"><span>Cập nhật gần nhất</span><strong>${escapeHtml(u.updated_at || '-')}</strong></div>
      </div>

      <div class="drawer-stat-row">
        <div class="drawer-stat-box"><strong>${u.recognitions_count ?? 0}</strong><span>Lượt quét AI</span></div>
        <div class="drawer-stat-box"><strong>${u.favorites_count ?? 0}</strong><span>Món yêu thích</span></div>
        <div class="drawer-stat-box"><strong>${u.feedbacks_count ?? 0}</strong><span>Phản hồi</span></div>
      </div>

      <div style="display:flex; justify-content:space-between; align-items:center; margin:18px 0 10px;">
        <h4 style="font-size:14px; font-weight:800;">Lịch sử nhận dạng gần đây</h4>
        <button class="btn btn-outline btn-sm" onclick="openUserEditModal(${u.id})"><i class="fas fa-pen"></i> Sửa</button>
      </div>

      ${
        recent.length
          ? `<div class="activity-feed">${recent
              .map(
                (r) => `
              <div class="activity-item">
                <div class="activity-icon recognition"><i class="fas fa-camera"></i></div>
                <div class="activity-content">
                  <div class="activity-title">${escapeHtml(r.predicted_food || '-')}</div>
                  <div class="activity-sub">Độ tin cậy: ${escapeHtml(r.confidence_score || '-')} · ${escapeHtml(r.status || '')}</div>
                </div>
                <div class="activity-time">${escapeHtml(r.created_at || '')}</div>
              </div>`
              )
              .join('')}</div>`
          : renderEmptyBox('Chưa có lượt nhận dạng nào', '', 'fa-camera')
      }
    `;
  } catch (e) {
    body.innerHTML = renderErrorBox(e.message, `openUserDrawer(${userId})`);
  }
}

function closeUserDrawer() {
  const drawer = document.getElementById('user-detail-drawer');
  const backdrop = document.getElementById('user-drawer-backdrop');
  if (drawer) {
    drawer.classList.remove('open');
    drawer.setAttribute('aria-hidden', 'true');
  }
  if (backdrop) backdrop.classList.remove('open');
}

function openUserEditModal(userId) {
  const user = allUsersData.find((u) => u.id === userId);
  if (!user) return;
  document.getElementById('edit-user-id').value = user.id;
  document.getElementById('user-edit-modal-title').textContent = `Chỉnh Sửa: ${user.full_name}`;
  document.getElementById('edit-user-name').value = user.full_name || '';
  document.getElementById('edit-user-phone').value = user.phone || '';
  document.getElementById('edit-user-role').value = user.role || 'user';
  document.getElementById('edit-user-active').value = user.is_active ? 'true' : 'false';
  openModal('modal-user-edit');
}

async function handleSaveUserEdit(event) {
  event.preventDefault();
  const userId = document.getElementById('edit-user-id').value;
  const btn = document.getElementById('user-edit-submit-btn');
  const payload = {
    full_name: document.getElementById('edit-user-name').value.trim(),
    phone: document.getElementById('edit-user-phone').value.trim() || null,
    role: document.getElementById('edit-user-role').value,
    is_active: document.getElementById('edit-user-active').value === 'true',
  };

  btn.disabled = true;
  try {
    await apiFetch(`/admin/users/${userId}`, {
      method: 'PUT',
      body: JSON.stringify(payload),
    });
    closeModal('modal-user-edit');
    showToast('Đã cập nhật thông tin người dùng!');
    await loadUsersTable();
    const drawer = document.getElementById('user-detail-drawer');
    if (drawer && drawer.classList.contains('open')) {
      openUserDrawer(parseInt(userId, 10));
    }
  } catch (e) {
    showToast(e.message, 'error');
  } finally {
    btn.disabled = false;
  }
}

function confirmToggleUser(userId, fullName, isActive) {
  openConfirmModal({
    title: isActive ? 'Khóa tài khoản?' : 'Mở khóa tài khoản?',
    message: isActive
      ? `Tài khoản "${fullName}" sẽ tạm thời không thể đăng nhập.`
      : `Khôi phục quyền đăng nhập cho "${fullName}"?`,
    okText: isActive ? 'Khóa tài khoản' : 'Mở khóa',
    iconClass: isActive ? 'fa-user-lock' : 'fa-user-check',
    isWarn: true,
    onConfirm: async () => {
      try {
        await apiFetch(`/admin/users/${userId}/toggle-status`, { method: 'PUT' });
        showToast('Đã cập nhật trạng thái tài khoản!');
        await loadUsersTable();
      } catch (e) {
        showToast(e.message, 'error');
      }
    },
  });
}

async function loadFeedbacksTable() {
  const tbody = document.getElementById('feedbacks-tbody');
  const countEl = document.getElementById('feedbacks-count-label');
  if (!tbody) return;
  try {
    const fbs = await apiFetch('/feedbacks');
    if (countEl) countEl.textContent = fbs.length;
    tbody.innerHTML = fbs.length
      ? fbs
          .map((fb) => {
            const isResolved = fb.status === 'RESOLVED';
            const nextStatus = isResolved ? 'PENDING' : 'RESOLVED';
            return `
        <tr>
          <td><strong>#${fb.id}</strong></td>
          <td>${escapeHtml(fb.food_name || 'Đánh giá chung')}</td>
          <td><span class="badge badge-warning">★ ${fb.rating || 5}/5</span></td>
          <td>${escapeHtml(fb.comment)}</td>
          <td>${escapeHtml(fb.contact_email || '-')}</td>
          <td><span class="badge ${isResolved ? 'badge-success' : 'badge-secondary'}">${isResolved ? 'Đã xử lý' : 'Chờ xử lý'}</span></td>
          <td><small class="text-muted">${escapeHtml(fb.created_at)}</small></td>
          <td>
            <div class="action-group">
              <button class="btn-action btn-action-edit" title="${isResolved ? 'Đánh dấu chờ xử lý' : 'Đánh dấu đã xử lý'}" onclick="toggleFeedbackStatus(${fb.id}, '${nextStatus}')">
                <i class="fas ${isResolved ? 'fa-rotate-left' : 'fa-check'}"></i>
              </button>
              <button class="btn-action btn-action-delete" title="Xóa phản hồi" onclick="confirmDeleteFeedback(${fb.id})">
                <i class="fas fa-trash"></i>
              </button>
            </div>
          </td>
        </tr>`;
          })
          .join('')
      : '<tr><td colspan="8" class="text-center text-muted">Chưa có phản hồi nào.</td></tr>';
  } catch (e) {
    showToast(e.message, 'error');
  }
}

async function toggleFeedbackStatus(id, nextStatus) {
  try {
    await apiFetch(`/admin/feedbacks/${id}/status`, {
      method: 'PUT',
      body: JSON.stringify({ status: nextStatus }),
    });
    showToast('Đã cập nhật trạng thái phản hồi!');
    loadFeedbacksTable();
  } catch (e) {
    showToast(e.message, 'error');
  }
}

function confirmDeleteFeedback(id) {
  openConfirmModal({
    title: 'Xóa phản hồi?',
    message: `Bạn có chắc muốn xóa phản hồi #${id}?`,
    okText: 'Xóa phản hồi',
    onConfirm: async () => {
      await apiFetch(`/admin/feedbacks/${id}`, { method: 'DELETE' });
      showToast(`Đã xóa phản hồi #${id}.`);
      await loadFeedbacksTable();
    },
  });
}

// ================= 9. SYSTEM MODULE (ACTIVITY LOGS, BROADCAST, SETTINGS) =================
async function loadActivityLogsTable() {
  const tbody = document.getElementById('activity-logs-tbody');
  const countEl = document.getElementById('activity-logs-count-label');
  if (!tbody) return;
  renderTableSkeleton('activity-logs-tbody', 6, 5);

  const action = document.getElementById('activity-action-filter')?.value || '';
  const params = new URLSearchParams({ skip: '0', limit: '50' });
  if (action) params.set('action', action);

  try {
    const logs = await apiFetch(`/admin/activity-logs?${params.toString()}`);
    if (countEl) countEl.textContent = logs.length;
    if (!logs.length) {
      renderTableEmpty('activity-logs-tbody', 6, 'Chưa có nhật ký hoạt động', 'Các thao tác quản trị sẽ được ghi nhận tại đây.', 'fa-clock-rotate-left');
      return;
    }

    const actionBadgeClass = {
      CREATE: 'badge-success',
      UPDATE: 'badge-info',
      DELETE: 'badge-danger',
      TOGGLE: 'badge-warning',
      ACTIVATE: 'badge-success',
      BROADCAST: 'badge-info',
      CONFIG: 'badge-warning',
    };

    tbody.innerHTML = logs
      .map(
        (log) => `
      <tr>
        <td><strong>#${log.id}</strong></td>
        <td><strong>${escapeHtml(log.admin_name || 'Admin')}</strong></td>
        <td><span class="badge ${actionBadgeClass[log.action] || 'badge-secondary'}">${escapeHtml(log.action)}</span></td>
        <td><code>${escapeHtml(log.entity || '-')}</code> ${log.entity_id ? `#${log.entity_id}` : ''}</td>
        <td>${escapeHtml(log.description || '-')}</td>
        <td><small class="text-muted">${escapeHtml(log.created_at || '')}</small></td>
      </tr>`
      )
      .join('');
  } catch (e) {
    renderTableError('activity-logs-tbody', 6, e.message, 'loadActivityLogsTable()');
  }
}

function resetBroadcastFormIfNeeded() {
  // Form stays ready for admin input
}

function confirmBroadcastNotification(event) {
  event.preventDefault();
  const title = document.getElementById('notif-title').value.trim();
  const message = document.getElementById('notif-message').value.trim();
  const type = document.getElementById('notif-type').value;
  if (!title || !message) return;

  openConfirmModal({
    title: 'Xác nhận gửi thông báo?',
    message: `Thông báo "${title}" (${type}) sẽ được gửi tới toàn bộ người dùng đang hoạt động.`,
    okText: 'Gửi ngay',
    iconClass: 'fa-bullhorn',
    isWarn: true,
    onConfirm: async () => {
      try {
        const res = await apiFetch('/admin/notifications/broadcast', {
          method: 'POST',
          body: JSON.stringify({ title, message, type }),
        });
        showToast(`Đã gửi thông báo đến ${res?.sent_count ?? 0} người dùng!`);
        document.getElementById('broadcast-form').reset();
      } catch (e) {
        showToast(e.message, 'error');
      }
    },
  });
}

function formatUptime(seconds) {
  const s = Math.max(0, Math.floor(seconds || 0));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const sec = s % 60;
  return `${h}h ${m}m ${sec}s`;
}

function syncThresholdInput(source) {
  const rangeEl = document.getElementById('setting-confidence-range');
  const numEl = document.getElementById('setting-confidence-threshold');
  if (!rangeEl || !numEl) return;
  if (source === 'range') numEl.value = rangeEl.value;
  else rangeEl.value = numEl.value;
}

async function loadSettingsView() {
  const limitSelect = document.getElementById('setting-page-limit');
  if (limitSelect) limitSelect.value = localStorage.getItem('mekong_admin_limit') || '100';

  try {
    const [health, info] = await Promise.all([
      fetch(`${API_ORIGIN}/health`).then((r) => r.json()).catch(() => null),
      apiFetch('/admin/system-info').catch(() => null),
    ]);

    document.getElementById('set-health-status').textContent =
      health && health.status === 'healthy' ? 'Đang hoạt động (Healthy)' : 'Không phản hồi';

    if (info) {
      document.getElementById('set-project-version').textContent = `${info.project_name || 'Mekong Food AI'} · v${info.version || '1.0'}`;
      document.getElementById('set-model-loaded').textContent = info.model_loaded
        ? `Đã nạp (${info.model_version || 'MobileNetV3'})`
        : 'Chưa nạp';
      document.getElementById('set-classes-count').textContent = `${info.classes_count ?? 25} lớp món ăn`;
      document.getElementById('set-db-engine').textContent = info.database_engine || '-';
      document.getElementById('set-uptime').textContent = formatUptime(info.uptime_seconds);
      document.getElementById('set-runtime-env').textContent = `Python ${info.python_version || '-'} · Max ${info.max_upload_mb ?? 10} MB`;

      const threshold = info.confidence_threshold ?? 0.35;
      const rangeEl = document.getElementById('setting-confidence-range');
      const numEl = document.getElementById('setting-confidence-threshold');
      if (rangeEl) rangeEl.value = threshold;
      if (numEl) numEl.value = threshold;
    } else if (health) {
      document.getElementById('set-model-loaded').textContent = health.model_loaded ? 'Đã nạp sẵn sàng' : 'Chưa nạp';
    }
  } catch {
    document.getElementById('set-health-status').textContent = 'Không kết nối được';
  }
}

async function handleSaveSystemConfig(event) {
  event.preventDefault();
  const numEl = document.getElementById('setting-confidence-threshold');
  const btn = document.getElementById('save-config-btn');
  const val = parseFloat(numEl.value);
  if (Number.isNaN(val) || val < 0.05 || val > 0.95) {
    showToast('Ngưỡng tin cậy phải nằm trong khoảng 0.05 – 0.95.', 'error');
    return;
  }

  btn.disabled = true;
  try {
    await apiFetch('/admin/system-config', {
      method: 'PUT',
      body: JSON.stringify({ confidence_threshold: val }),
    });
    showToast(`Đã cập nhật ngưỡng tin cậy AI thành ${val}!`);
    loadSettingsView();
  } catch (e) {
    showToast(e.message, 'error');
  } finally {
    btn.disabled = false;
  }
}

function saveAdminUiSettings() {
  const val = document.getElementById('setting-page-limit').value;
  localStorage.setItem('mekong_admin_limit', val);
  showToast('Đã lưu tùy chọn hiển thị!');
}

async function loadProfileView() {
  try {
    const profile = await apiFetch('/users/profile');
    document.getElementById('profile-name').value = profile.full_name || '';
    document.getElementById('profile-phone').value = profile.phone || '';
    document.getElementById('profile-email').value = profile.email || '';
    document.getElementById('profile-role').value = (profile.role || 'admin').toUpperCase();
  } catch (e) {
    showToast(e.message, 'error');
  }
}

async function handleUpdateProfile(event) {
  event.preventDefault();
  const fullName = document.getElementById('profile-name').value.trim();
  const phone = document.getElementById('profile-phone').value.trim();
  try {
    const updated = await apiFetch('/users/profile', {
      method: 'PUT',
      body: JSON.stringify({ full_name: fullName, phone: phone || null }),
    });
    currentUser = { ...currentUser, full_name: updated.full_name, phone: updated.phone };
    localStorage.setItem('mekong_admin_user', JSON.stringify(currentUser));
    updateAdminProfileUI();
    showToast('Đã cập nhật hồ sơ quản trị viên!');
  } catch (e) {
    showToast(e.message, 'error');
  }
}

async function handleChangePassword(event) {
  event.preventDefault();
  const currentPassword = document.getElementById('pw-current').value;
  const newPassword = document.getElementById('pw-new').value;
  const confirmPassword = document.getElementById('pw-confirm').value;

  if (newPassword !== confirmPassword) {
    showToast('Xác nhận mật khẩu mới không khớp.', 'error');
    return;
  }

  try {
    await apiFetch('/users/change-password', {
      method: 'PUT',
      body: JSON.stringify({ current_password: currentPassword, new_password: newPassword }),
    });
    document.getElementById('pw-current').value = '';
    document.getElementById('pw-new').value = '';
    document.getElementById('pw-confirm').value = '';
    showToast('Đổi mật khẩu thành công!');
  } catch (e) {
    showToast(e.message, 'error');
  }
}

// ================= HELPERS =================
function showToast(message, type = 'success') {
  const container = document.getElementById('toast-container');
  if (!container) return;
  const toast = document.createElement('div');
  toast.className = `toast ${type === 'error' ? 'error' : ''}`;
  const icon = type === 'error' ? 'fa-circle-exclamation' : 'fa-circle-check';
  toast.innerHTML = `<i class="fas ${icon}"></i> <span>${escapeHtml(message)}</span>`;
  container.appendChild(toast);
  setTimeout(() => {
    toast.classList.add('toast-leaving');
    setTimeout(() => toast.remove(), 200);
  }, 3300);
}

function openModal(id) {
  const modal = document.getElementById(id);
  if (!modal) return;
  if (modal._closeTimer) {
    clearTimeout(modal._closeTimer);
    modal._closeTimer = null;
  }
  modal.classList.remove('closing');
  modal.style.display = 'flex';
}

function closeModal(id) {
  const modal = document.getElementById(id);
  if (!modal || modal.style.display === 'none') return;
  const prefersReduced = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (prefersReduced) {
    modal.classList.remove('closing');
    modal.style.display = 'none';
    return;
  }
  modal.classList.add('closing');
  if (modal._closeTimer) clearTimeout(modal._closeTimer);
  modal._closeTimer = setTimeout(() => {
    modal.style.display = 'none';
    modal.classList.remove('closing');
    modal._closeTimer = null;
  }, 180);
}
