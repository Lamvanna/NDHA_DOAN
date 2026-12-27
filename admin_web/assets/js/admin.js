/**
 * MEKONG FOOD AI - Admin Dashboard Script
 * Full CRUD & Analytics powered by FastAPI Backend (/api)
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
  setupNavigation();
  checkAuth();
});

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
  return data;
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
  loadViewData(currentViewId);
  showToast('Đã làm mới dữ liệu!');
}

function loadViewData(viewId) {
  if (viewId === 'view-dashboard') loadDashboard();
  else if (viewId === 'view-foods') loadFoodsTable();
  else if (viewId === 'view-food-form') populateFoodFormDropdowns();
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
  if (catSelect && catSelect.options.length === 0) {
    categoriesCache.forEach((c) => {
      catSelect.innerHTML += `<option value="${c.id}">${escapeHtml(c.name)}</option>`;
    });
  }
  if (provSelect && provSelect.options.length === 0) {
    provincesCache.forEach((p) => {
      provSelect.innerHTML += `<option value="${p.id}">${escapeHtml(p.name)}</option>`;
    });
  }
}

// ================= 1. DASHBOARD =================
async function loadDashboard() {
  try {
    const stats = await apiFetch('/admin/dashboard');
    document.getElementById('stat-total-foods').textContent = stats.total_foods;
    document.getElementById('stat-total-users').textContent = stats.total_users;
    document.getElementById('stat-total-recog').textContent = stats.total_recognitions;
    document.getElementById('stat-success-rate').textContent = `${stats.success_rate_percentage}%`;

    renderActivityChart(stats.recognitions_by_date || []);
    renderCategoryChart(stats.foods_by_category || []);
    renderTopFoodsTable(stats.top_recognized_foods || []);
  } catch (e) {
    showToast(`Không tải được Dashboard: ${e.message}`, 'error');
  }
}

function renderActivityChart(activityData) {
  const ctx = document.getElementById('chart-activity');
  if (!ctx) return;
  if (charts.activity) charts.activity.destroy();

  charts.activity = new Chart(ctx, {
    type: 'line',
    data: {
      labels: activityData.map((d) => d.date),
      datasets: [{
        label: 'Lượt nhận dạng',
        data: activityData.map((d) => d.count),
        borderColor: '#256343',
        backgroundColor: 'rgba(37, 99, 67, 0.12)',
        fill: true,
        tension: 0.35,
        borderWidth: 2.5,
        pointBackgroundColor: '#F39A35',
        pointBorderColor: '#FFFFFF',
        pointBorderWidth: 2,
        pointRadius: 4.5,
      }],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: {
        y: { beginAtZero: true, grid: { color: '#EEF3EE' } },
        x: { grid: { display: false } },
      },
    },
  });
}

function renderCategoryChart(categoryData) {
  const ctx = document.getElementById('chart-categories');
  if (!ctx) return;
  if (charts.categories) charts.categories.destroy();

  charts.categories = new Chart(ctx, {
    type: 'doughnut',
    data: {
      labels: categoryData.map((d) => d.category),
      datasets: [{
        data: categoryData.map((d) => d.count),
        backgroundColor: ['#256343', '#3D8C60', '#6CC08D', '#F39A35', '#7B5033', '#0284C7'],
        borderWidth: 2,
        borderColor: '#FFFFFF',
      }],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      cutout: '62%',
      plugins: {
        legend: { position: 'bottom', labels: { boxWidth: 11, padding: 12, font: { size: 11.5 } } },
      },
    },
  });
}

function renderTopFoodsTable(topFoods) {
  const tbody = document.getElementById('top-foods-tbody');
  if (!tbody) return;
  tbody.innerHTML = '';
  topFoods.forEach((f, idx) => {
    const tr = document.createElement('tr');
    tr.innerHTML = `
      <td><strong>#${idx + 1}</strong></td>
      <td><strong>${escapeHtml(f.name)}</strong></td>
      <td><code>${escapeHtml(f.label)}</code></td>
      <td><span class="badge badge-success">${f.recognition_count} lượt</span></td>
      <td>${f.view_count} lượt</td>
    `;
    tbody.appendChild(tr);
  });
}

// ================= 2. FOODS CRUD =================
async function loadFoodsTable() {
  const tbody = document.getElementById('foods-table-body');
  if (!tbody) return;
  tbody.innerHTML = '<tr><td colspan="7" class="text-center">Đang tải danh sách món ăn...</td></tr>';

  try {
    const limit = localStorage.getItem('mekong_admin_limit') || '100';
    allFoodsData = await apiFetch(`/foods?limit=${limit}`);
    filterFoodsTable();
  } catch (err) {
    tbody.innerHTML = `<tr><td colspan="7" class="text-danger text-center">${escapeHtml(err.message)}</td></tr>`;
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
    tbody.innerHTML = '<tr><td colspan="7" class="text-center text-muted">Không có món ăn phù hợp bộ lọc.</td></tr>';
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
          <button class="btn btn-outline btn-icon" title="Xem chi tiết" onclick="viewFoodDetail(${f.id})"><i class="fas fa-eye"></i></button>
          <button class="btn btn-outline btn-icon" title="Chỉnh sửa" onclick="editFood(${f.id})"><i class="fas fa-pen"></i></button>
          <button class="btn btn-outline btn-icon text-danger" title="Xóa món" onclick="deleteFood(${f.id}, '${escapeHtml(f.name)}')"><i class="fas fa-trash"></i></button>
        </div>
      </td>
    `;
    tbody.appendChild(tr);
  });
}

function prepareAddFood() {
  document.getElementById('edit-food-id').value = '';
  document.getElementById('form-food').reset();
  document.getElementById('food-form-title').innerHTML = '<i class="fas fa-plus-circle text-primary"></i> Thêm Món Ăn Mới';
  document.getElementById('food-submit-btn').innerHTML = '<i class="fas fa-save"></i> Lưu Món Ăn Mới';
}

function openCreateFoodForm() {
  prepareAddFood();
  switchView('view-food-form');
}

function autoFillSlugIfCreating() {
  if (document.getElementById('edit-food-id').value) return;
  const name = document.getElementById('food-name').value;
  const slug = name
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/đ/g, 'd')
    .replace(/Đ/g, 'd')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '');
  document.getElementById('food-slug').value = slug;
  document.getElementById('food-label').value = slug.replace(/-/g, '_');
}

async function editFood(id) {
  try {
    await ensureReferenceData();
    const f = await apiFetch(`/foods/${id}`);
    switchView('view-food-form');

    document.getElementById('edit-food-id').value = f.id;
    document.getElementById('food-form-title').innerHTML = `<i class="fas fa-pen text-primary"></i> Chỉnh Sửa: ${escapeHtml(f.name)}`;
    document.getElementById('food-submit-btn').innerHTML = '<i class="fas fa-save"></i> Cập Nhật Món Ăn';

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
  } catch (err) {
    showToast(`Không tải được thông tin món ăn: ${err.message}`, 'error');
  }
}

async function handleSaveFood(event) {
  event.preventDefault();
  const editId = document.getElementById('edit-food-id').value;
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

  try {
    if (editId) {
      await apiFetch(`/foods/${editId}`, { method: 'PUT', body: JSON.stringify(payload) });
      showToast('Đã cập nhật thông tin món ăn!');
    } else {
      await apiFetch('/foods', { method: 'POST', body: JSON.stringify(payload) });
      showToast('Đã thêm món ăn mới thành công!');
    }
    prepareAddFood();
    switchView('view-foods');
  } catch (err) {
    showToast(err.message, 'error');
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
          <div class="action-group" style="margin-bottom: 10px;">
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
    document.getElementById('modal-detail').style.display = 'flex';
  } catch (e) {
    showToast(`Không tải được chi tiết: ${e.message}`, 'error');
  }
}

async function deleteFood(id, name) {
  if (!confirm(`Bạn có chắc chắn muốn xóa món "${name}"?`)) return;
  try {
    await apiFetch(`/foods/${id}`, { method: 'DELETE' });
    showToast(`Đã xóa món "${name}".`);
    loadFoodsTable();
  } catch (e) {
    showToast(`Lỗi khi xóa món: ${e.message}`, 'error');
  }
}

// ================= 3. CATEGORIES & PROVINCES =================
async function loadCategoriesTable() {
  const tbody = document.getElementById('categories-tbody');
  if (!tbody) return;
  try {
    const cats = await apiFetch('/categories');
    categoriesCache = cats;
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
        </tr>
      `;
    });
  } catch (e) {
    showToast(e.message, 'error');
  }
}

function openAddCategoryModal() {
  document.getElementById('modal-add-category').style.display = 'flex';
}

async function handleCreateCategory(event) {
  event.preventDefault();
  const payload = {
    name: document.getElementById('cat-name').value.trim(),
    slug: document.getElementById('cat-slug').value.trim(),
    icon: document.getElementById('cat-icon').value.trim() || 'restaurant',
    description: document.getElementById('cat-desc').value.trim() || null,
  };
  try {
    await apiFetch('/categories', { method: 'POST', body: JSON.stringify(payload) });
    closeModal('modal-add-category');
    showToast('Đã thêm danh mục mới!');
    await ensureReferenceData();
    loadCategoriesTable();
  } catch (e) {
    showToast(e.message, 'error');
  }
}

async function loadProvincesTable() {
  const tbody = document.getElementById('provinces-tbody');
  if (!tbody) return;
  try {
    const provs = await apiFetch('/provinces');
    provincesCache = provs;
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
        </tr>
      `;
    });
  } catch (e) {
    showToast(e.message, 'error');
  }
}

// ================= 4. IMAGES LIBRARY =================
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
      return `
        <div class="gallery-item" onclick="openImagePreview('${escapeHtml(fullUrl)}', '${escapeHtml(item.title)}', '${escapeHtml(item.subtitle)}')">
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

function openImagePreview(url, title, subtitle) {
  document.getElementById('modal-detail-title').textContent = title;
  document.getElementById('modal-detail-body').innerHTML = `
    <div style="text-align: center;">
      <img src="${url}" style="max-width: 100%; max-height: 62vh; border-radius: 14px; object-fit: contain; border: 1px solid var(--border-color);">
      <p class="text-muted" style="margin-top: 10px; font-size: 13px;">${escapeHtml(subtitle)}</p>
    </div>
  `;
  document.getElementById('modal-detail').style.display = 'flex';
}

// ================= 5. INGREDIENTS =================
async function loadIngredientsTable() {
  const tbody = document.getElementById('ingredients-tbody');
  if (!tbody) return;
  tbody.innerHTML = '<tr><td colspan="5" class="text-center">Đang tải danh sách nguyên liệu...</td></tr>';
  try {
    allIngredientsData = await apiFetch('/admin/ingredients');
    const typeSelect = document.getElementById('ingredient-type-filter');
    if (typeSelect) {
      const types = [...new Set(allIngredientsData.map((i) => i.type).filter(Boolean))];
      typeSelect.innerHTML = '<option value="">Tất cả nhóm nguyên liệu</option>';
      types.forEach((t) => {
        typeSelect.innerHTML += `<option value="${escapeHtml(t)}">${escapeHtml(t)}</option>`;
      });
    }
    filterIngredientsTable();
  } catch (e) {
    tbody.innerHTML = `<tr><td colspan="5" class="text-danger text-center">${escapeHtml(e.message)}</td></tr>`;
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
      </tr>`
        )
        .join('')
    : '<tr><td colspan="5" class="text-center text-muted">Không có nguyên liệu phù hợp.</td></tr>';
}

// ================= 6. RECOGNITION LOGS & AI =================
function setRecogStatusFilter(statusVal, btn) {
  currentRecogStatus = statusVal;
  document.querySelectorAll('#recog-status-tabs .pill-tab').forEach((el) => el.classList.remove('active'));
  if (btn) btn.classList.add('active');
  loadRecognitionsTable();
}

async function loadRecognitionsTable() {
  const tbody = document.getElementById('recognitions-tbody');
  const countEl = document.getElementById('recognitions-count-label');
  if (!tbody) return;
  tbody.innerHTML = '<tr><td colspan="8" class="text-center">Đang tải nhật ký nhận dạng...</td></tr>';

  try {
    const qs = currentRecogStatus ? `?status_filter=${encodeURIComponent(currentRecogStatus)}` : '';
    const logs = await apiFetch(`/admin/recognitions${qs}`);
    if (countEl) countEl.textContent = logs.length;

    if (!logs.length) {
      tbody.innerHTML = '<tr><td colspan="8" class="text-center text-muted">Chưa có bản ghi nhận dạng nào.</td></tr>';
      return;
    }

    tbody.innerHTML = logs
      .map((l) => {
        const imgUrl = resolveMediaUrl(l.image_url);
        const statusBadge =
          l.status === 'SUCCESS'
            ? '<span class="badge badge-success">Thành công</span>'
            : '<span class="badge badge-warning">Tin cậy thấp</span>';
        return `
          <tr>
            <td><strong>#${l.id}</strong></td>
            <td><img src="${imgUrl}" class="thumb-sm" style="cursor:pointer;" onclick="openImagePreview('${escapeHtml(imgUrl)}', '${escapeHtml(l.predicted_food)}', 'Độ tin cậy: ${escapeHtml(l.confidence_score)}')" onerror="this.src='assets/img/logo.png'"></td>
            <td>${escapeHtml(l.user_name || 'Khách')}</td>
            <td><strong>${escapeHtml(l.predicted_food)}</strong></td>
            <td><span class="badge badge-info">${escapeHtml(l.confidence_score)}</span></td>
            <td><code>${escapeHtml(l.latency_ms)}</code></td>
            <td>${statusBadge}</td>
            <td><small class="text-muted">${escapeHtml(l.created_at)}</small></td>
          </tr>
        `;
      })
      .join('');
  } catch (e) {
    tbody.innerHTML = `<tr><td colspan="8" class="text-danger text-center">${escapeHtml(e.message)}</td></tr>`;
  }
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

  const models = ['MobileNetV3-Small', 'ResNet-18', 'EfficientNet-B0'];
  charts.evalAcc = new Chart(ctxAcc, {
    type: 'bar',
    data: {
      labels: models,
      datasets: [
        { label: 'Top-1 (%)', data: [99.2, 93.1, 95.1], backgroundColor: '#256343', borderRadius: 6 },
        { label: 'Top-3 (%)', data: [100.0, 97.8, 98.9], backgroundColor: '#F39A35', borderRadius: 6 },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      scales: { y: { min: 80, max: 100 } },
    },
  });

  charts.evalLat = new Chart(ctxLat, {
    type: 'bar',
    data: {
      labels: models,
      datasets: [
        { label: 'Độ trễ CPU (ms)', data: [9.37, 21.38, 23.72], backgroundColor: '#0284C7', borderRadius: 6 },
        { label: 'Dung lượng (MB)', data: [5.89, 42.68, 15.41], backgroundColor: '#7B5033', borderRadius: 6 },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      scales: { y: { beginAtZero: true } },
    },
  });
}

// ================= 7. REPORTS, USERS, FEEDBACKS, SETTINGS, PROFILE =================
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

async function loadUsersTable() {
  const tbody = document.getElementById('users-tbody');
  if (!tbody) return;
  try {
    allUsersData = await apiFetch('/admin/users');
    filterUsersTable();
  } catch (e) {
    showToast(e.message, 'error');
  }
}

function filterUsersTable() {
  const tbody = document.getElementById('users-tbody');
  const countEl = document.getElementById('users-count-label');
  const keyword = (document.getElementById('user-search-input')?.value || '').toLowerCase().trim();
  const filtered = allUsersData.filter(
    (u) => !keyword || u.full_name.toLowerCase().includes(keyword) || u.email.toLowerCase().includes(keyword)
  );
  if (countEl) countEl.textContent = filtered.length;
  tbody.innerHTML = filtered
    .map(
      (u) => `
    <tr>
      <td><strong>#${u.id}</strong></td>
      <td><strong>${escapeHtml(u.full_name)}</strong></td>
      <td>${escapeHtml(u.email)}</td>
      <td><span class="badge ${u.role === 'admin' ? 'badge-warning' : 'badge-secondary'}">${escapeHtml(u.role)}</span></td>
      <td><span class="badge ${u.is_active ? 'badge-success' : 'badge-danger'}">${u.is_active ? 'Đang hoạt động' : 'Đã khóa'}</span></td>
      <td><small class="text-muted">${escapeHtml(u.created_at)}</small></td>
      <td>
        <button class="btn btn-outline btn-sm" onclick="toggleUserStatus(${u.id})">
          ${u.is_active ? 'Khóa' : 'Mở khóa'}
        </button>
      </td>
    </tr>`
    )
    .join('');
}

async function toggleUserStatus(userId) {
  try {
    await apiFetch(`/admin/users/${userId}/toggle-status`, { method: 'PUT' });
    showToast('Đã cập nhật trạng thái tài khoản!');
    loadUsersTable();
  } catch (e) {
    showToast(e.message, 'error');
  }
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
          .map(
            (fb) => `
        <tr>
          <td><strong>#${fb.id}</strong></td>
          <td>${escapeHtml(fb.food_name || 'Đánh giá chung')}</td>
          <td><span class="badge badge-warning">★ ${fb.rating || 5}/5</span></td>
          <td>${escapeHtml(fb.comment)}</td>
          <td>${escapeHtml(fb.contact_email || '-')}</td>
          <td><small class="text-muted">${escapeHtml(fb.created_at)}</small></td>
        </tr>`
          )
          .join('')
      : '<tr><td colspan="6" class="text-center text-muted">Chưa có phản hồi nào.</td></tr>';
  } catch (e) {
    showToast(e.message, 'error');
  }
}

async function loadSettingsView() {
  const limitSelect = document.getElementById('setting-page-limit');
  if (limitSelect) limitSelect.value = localStorage.getItem('mekong_admin_limit') || '100';
  try {
    const h = await fetch(`${API_ORIGIN}/health`).then((r) => r.json());
    document.getElementById('set-health-status').textContent = h.status === 'healthy' ? 'Đang hoạt động (Healthy)' : h.status;
    document.getElementById('set-model-loaded').textContent = h.model_loaded ? 'Đã nạp sẵn sàng (MobileNetV3)' : 'Chưa nạp';
  } catch {
    document.getElementById('set-health-status').textContent = 'Không kết nối được';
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
  setTimeout(() => toast.remove(), 3500);
}

function closeModal(id) {
  const modal = document.getElementById(id);
  if (modal) modal.style.display = 'none';
}
