/**
 * MEKONG FOOD AI - Admin Dashboard Application Script
 * Connects directly to FastAPI backend (/api/admin, /api/foods, /api/categories, /api/auth)
 * Powers all 17 admin screens, Chart.js visualizations, and AI model evaluation.
 */

const isLocalStaticPreview =
  window.location.protocol === 'file:' ||
  ((window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1') &&
    window.location.port !== '8000');

const API_BASE = isLocalStaticPreview
  ? 'http://localhost:8000/api'
  : '/api';

let authToken = localStorage.getItem('mekong_admin_token') || '';
let currentUser = JSON.parse(localStorage.getItem('mekong_admin_user') || 'null');
let charts = {};

// ================= INITIALIZATION =================
document.addEventListener('DOMContentLoaded', () => {
  checkAuth();
  setupNavigation();
});

function checkAuth() {
  const overlay = document.getElementById('login-overlay');
  if (!authToken || !currentUser) {
    if (overlay) overlay.style.display = 'flex';
  } else {
    if (overlay) overlay.style.display = 'none';
    updateAdminProfileUI();
    loadDashboard();
  }
}

// ================= LOGIN / LOGOUT =================
async function handleLogin(event) {
  event.preventDefault();
  const email = document.getElementById('login-email').value;
  const password = document.getElementById('login-password').value;

  try {
    const res = await fetch(`${API_BASE}/auth/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password })
    });

    const data = await res.json();
    if (!res.ok) throw new Error(data.detail || 'Đăng nhập không thành công');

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
    loadDashboard();
  } catch (err) {
    alert(err.message);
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
  if (currentUser) {
    document.getElementById('admin-display-name').textContent = currentUser.full_name;
    document.getElementById('admin-email').textContent = currentUser.email;
  }
}

// ================= NAVIGATION BETWEEN 17 SCREENS =================
function setupNavigation() {
  const navItems = document.querySelectorAll('.nav-item');
  navItems.forEach(item => {
    item.addEventListener('click', () => {
      const targetView = item.getAttribute('data-view');
      switchView(targetView);
    });
  });
}

function switchView(viewId) {
  // Update sidebar active class
  document.querySelectorAll('.nav-item').forEach(el => el.classList.remove('active'));
  const activeNav = document.querySelector(`.nav-item[data-view="${viewId}"]`);
  if (activeNav) activeNav.classList.add('active');

  // Switch visible container
  document.querySelectorAll('.admin-view').forEach(v => v.classList.remove('active'));
  const target = document.getElementById(viewId);
  if (target) {
    target.classList.add('active');

    // Update header title
    const titleEl = document.getElementById('current-view-title');
    if (titleEl && activeNav) {
      titleEl.textContent = activeNav.querySelector('span').textContent;
    }

    // Trigger data loader for view
    if (viewId === 'view-dashboard') loadDashboard();
    else if (viewId === 'view-foods') loadFoodsTable();
    else if (viewId === 'view-categories') loadCategoriesTable();
    else if (viewId === 'view-provinces') loadProvincesTable();
    else if (viewId === 'view-users') loadUsersTable();
    else if (viewId === 'view-recognitions') loadRecognitionsTable();
    else if (viewId === 'view-ai-models') loadAIModelsTable();
    else if (viewId === 'view-ai-evaluation') loadAIEvaluation();
    else if (viewId === 'view-feedbacks') loadFeedbacksTable();
  }
}

// ================= 1. DASHBOARD & CHARTS =================
async function loadDashboard() {
  try {
    const res = await fetch(`${API_BASE}/admin/dashboard`, {
      headers: { 'Authorization': `Bearer ${authToken}` }
    });
    if (!res.ok) return;
    const stats = await res.json();

    document.getElementById('stat-total-foods').textContent = stats.total_foods;
    document.getElementById('stat-total-users').textContent = stats.total_users;
    document.getElementById('stat-total-recog').textContent = stats.total_recognitions;
    document.getElementById('stat-success-rate').textContent = `${stats.success_rate_percentage}%`;

    // Render Charts
    renderActivityChart(stats.recognitions_by_date);
    renderCategoryChart(stats.foods_by_category);
    renderTopFoodsTable(stats.top_recognized_foods);
  } catch (e) {
    console.error('Failed to load dashboard:', e);
  }
}

function renderActivityChart(activityData) {
  const ctx = document.getElementById('chart-activity');
  if (!ctx) return;
  if (charts.activity) charts.activity.destroy();

  const labels = activityData.map(d => d.date);
  const data = activityData.map(d => d.count);

  charts.activity = new Chart(ctx, {
    type: 'line',
    data: {
      labels: labels,
      datasets: [{
        label: 'Số lượt nhận dạng món ăn',
        data: data,
        borderColor: '#28613F',
        backgroundColor: 'rgba(40, 97, 63, 0.12)',
        fill: true,
        tension: 0.35,
        borderWidth: 2.5,
        pointBackgroundColor: '#F39A35',
        pointRadius: 4
      }]
    },
    options: {
      responsive: true,
      plugins: { legend: { display: false } },
      scales: {
        y: { beginAtZero: true, grid: { color: '#F1F2EC' } },
        x: { grid: { display: false } }
      }
    }
  });
}

function renderCategoryChart(categoryData) {
  const ctx = document.getElementById('chart-categories');
  if (!ctx) return;
  if (charts.categories) charts.categories.destroy();

  const labels = categoryData.map(d => d.category);
  const data = categoryData.map(d => d.count);

  charts.categories = new Chart(ctx, {
    type: 'doughnut',
    data: {
      labels: labels,
      datasets: [{
        data: data,
        backgroundColor: ['#28613F', '#3D7A55', '#5DB07E', '#F39A35', '#D4A373', '#79543A']
      }]
    },
    options: {
      responsive: true,
      plugins: {
        legend: { position: 'bottom', labels: { boxWidth: 12, font: { size: 11 } } }
      }
    }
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
      <td><strong>${f.name}</strong></td>
      <td><code>${f.label}</code></td>
      <td><span class="badge badge-success">${f.recognition_count} lượt</span></td>
      <td>${f.view_count}</td>
    `;
    tbody.appendChild(tr);
  });
}

// ================= 2. QUẢN LÝ MÓN ĂN (FOODS) =================
let allFoodsData = [];

async function loadFoodsTable() {
  const tbody = document.getElementById('foods-table-body');
  if (!tbody) return;
  tbody.innerHTML = '<tr><td colspan="7" class="text-center">Đang tải danh sách món ăn...</td></tr>';

  try {
    const res = await fetch(`${API_BASE}/foods?limit=100`);
    allFoodsData = await res.json();
    renderFoodsList(allFoodsData);
  } catch (err) {
    tbody.innerHTML = `<tr><td colspan="7" class="text-danger">Lỗi tải dữ liệu: ${err.message}</td></tr>`;
  }
}

function renderFoodsList(foods) {
  const tbody = document.getElementById('foods-table-body');
  if (!tbody) return;
  tbody.innerHTML = '';

  foods.forEach(f => {
    const tr = document.createElement('tr');
    tr.innerHTML = `
      <td><img src="${f.primary_image || '/uploads/foods/' + f.slug + '.jpg'}" style="width: 44px; height: 44px; border-radius: 8px; object-fit: cover;"></td>
      <td>
        <strong>${f.name}</strong><br>
        <small class="text-muted">${f.khmer_name || ''}</small>
      </td>
      <td><code>${f.ai_class_label}</code></td>
      <td><span class="badge badge-secondary">${f.category_name || '-'}</span></td>
      <td>${f.province_name || '-'}</td>
      <td>
        ${f.is_khmer_specialty ? '<span class="badge badge-khmer">Khmer Nam Bộ</span> ' : ''}
        ${f.is_featured ? '<span class="badge badge-warning">Nổi bật</span>' : ''}
      </td>
      <td>
        <button class="btn btn-outline btn-sm" onclick="viewFoodDetail(${f.id})"><i class="fas fa-eye"></i></button>
        <button class="btn btn-outline btn-sm" onclick="editFood(${f.id})"><i class="fas fa-edit"></i></button>
        <button class="btn btn-outline btn-sm text-danger" onclick="deleteFood(${f.id})"><i class="fas fa-trash"></i></button>
      </td>
    `;
    tbody.appendChild(tr);
  });
}

function filterFoodsTable() {
  const keyword = document.getElementById('food-search-input').value.toLowerCase();
  const filtered = allFoodsData.filter(f =>
    f.name.toLowerCase().includes(keyword) ||
    f.ai_class_label.toLowerCase().includes(keyword) ||
    (f.province_name && f.province_name.toLowerCase().includes(keyword))
  );
  renderFoodsList(filtered);
}

// ================= 3. THÊM MÓN ĂN MỚI =================
async function handleCreateFood(event) {
  event.preventDefault();
  const payload = {
    name: document.getElementById('new-food-name').value,
    khmer_name: document.getElementById('new-food-khmer').value || null,
    slug: document.getElementById('new-food-slug').value,
    ai_class_label: document.getElementById('new-food-label').value,
    category_id: parseInt(document.getElementById('new-food-category').value),
    province_id: parseInt(document.getElementById('new-food-province').value),
    short_description: document.getElementById('new-food-short').value,
    description: document.getElementById('new-food-desc').value,
    flavor_profile: document.getElementById('new-food-flavor').value,
    cooking_guide: document.getElementById('new-food-cooking').value,
    origin_history: document.getElementById('new-food-origin').value,
    cultural_significance: document.getElementById('new-food-culture').value,
    price_range: document.getElementById('new-food-price').value,
    is_khmer_specialty: document.getElementById('new-food-is-khmer').checked,
    is_featured: document.getElementById('new-food-is-featured').checked
  };

  try {
    const res = await fetch(`${API_BASE}/foods`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${authToken}`
      },
      body: JSON.stringify(payload)
    });
    if (!res.ok) {
      const err = await res.json();
      throw new Error(err.detail || 'Không thể tạo món ăn');
    }
    showToast('Tạo món ăn mới thành công!');
    document.getElementById('form-add-food').reset();
    switchView('view-foods');
  } catch (err) {
    alert(err.message);
  }
}

// ================= 4. CHI TIẾT & SỬA MÓN ĂN =================
async function viewFoodDetail(id) {
  try {
    const res = await fetch(`${API_BASE}/foods/${id}`);
    const f = await res.json();

    const modalBody = document.getElementById('modal-food-detail-body');
    modalBody.innerHTML = `
      <div style="display: flex; gap: 20px; margin-bottom: 16px;">
        <img src="${f.images[0]?.image_url || '/uploads/foods/' + f.slug + '.jpg'}" style="width: 140px; height: 140px; border-radius: 12px; object-fit: cover;">
        <div>
          <h3>${f.name}</h3>
          <p style="color: #6D4C41; font-weight: 600;">Khmer: ${f.khmer_name || 'Đang cập nhật'}</p>
          <p><span class="badge badge-success">${f.category_name}</span> <span class="badge badge-secondary">${f.province_name}</span></p>
          <p style="font-size: 13px; color: #666; margin-top: 6px;">${f.short_description}</p>
        </div>
      </div>
      <div style="background: #FAF9F6; padding: 14px; border-radius: 8px; margin-bottom: 12px;">
        <h4 style="color: #2E7D32; font-size: 13px; margin-bottom: 4px;">Nguồn gốc & Ý nghĩa văn hóa:</h4>
        <p style="font-size: 13px;">${f.cultural_significance || f.origin_history || 'Chưa có thông tin.'}</p>
      </div>
      <div style="background: #FAF9F6; padding: 14px; border-radius: 8px;">
        <h4 style="color: #2E7D32; font-size: 13px; margin-bottom: 4px;">Hướng dẫn chế biến:</h4>
        <p style="font-size: 13px;">${f.cooking_guide || 'Chưa có thông tin.'}</p>
      </div>
    `;
    document.getElementById('modal-food-detail').style.display = 'flex';
  } catch (e) {
    alert('Không thể tải chi tiết món ăn');
  }
}

async function deleteFood(id) {
  if (!confirm('Bạn có chắc chắn muốn xóa món ăn này khỏi hệ thống?')) return;
  try {
    const res = await fetch(`${API_BASE}/foods/${id}`, {
      method: 'DELETE',
      headers: { 'Authorization': `Bearer ${authToken}` }
    });
    if (res.ok) {
      showToast('Đã xóa món ăn thành công.');
      loadFoodsTable();
    }
  } catch (e) {
    alert('Lỗi khi xóa món ăn');
  }
}

// ================= 5. QUẢN LÝ DANH MỤC & ĐỊA PHƯƠNG =================
async function loadCategoriesTable() {
  const tbody = document.getElementById('categories-tbody');
  if (!tbody) return;
  const res = await fetch(`${API_BASE}/categories`);
  const cats = await res.json();
  tbody.innerHTML = '';
  cats.forEach(c => {
    tbody.innerHTML += `
      <tr>
        <td><strong>#${c.id}</strong></td>
        <td><strong>${c.name}</strong></td>
        <td><code>${c.slug}</code></td>
        <td><i class="material-icons">${c.icon || 'restaurant'}</i> ${c.icon || ''}</td>
        <td><span class="badge badge-success">${c.foods_count} món</span></td>
      </tr>
    `;
  });
}

async function loadProvincesTable() {
  const tbody = document.getElementById('provinces-tbody');
  if (!tbody) return;
  const res = await fetch(`${API_BASE}/provinces`);
  const provs = await res.json();
  tbody.innerHTML = '';
  provs.forEach(p => {
    tbody.innerHTML += `
      <tr>
        <td><strong>#${p.id}</strong></td>
        <td><strong>${p.name}</strong></td>
        <td>${p.region}</td>
        <td><small class="text-muted">${p.specialty_overview || '-'}</small></td>
        <td><span class="badge badge-warning">${p.foods_count} đặc sản</span></td>
      </tr>
    `;
  });
}

// ================= 6. LỊCH SỬ NHẬN DẠNG (RECOGNITIONS) =================
async function loadRecognitionsTable() {
  const tbody = document.getElementById('recognitions-tbody');
  if (!tbody) return;
  tbody.innerHTML = '<tr><td colspan="7">Đang tải nhật ký...</td></tr>';

  try {
    const res = await fetch(`${API_BASE}/admin/recognitions`, {
      headers: { 'Authorization': `Bearer ${authToken}` }
    });
    const logs = await res.json();
    tbody.innerHTML = '';
    logs.forEach(l => {
      const statusBadge = l.status === 'SUCCESS'
        ? '<span class="badge badge-success">Thành công</span>'
        : '<span class="badge badge-warning">Độ tin cậy thấp</span>';

      tbody.innerHTML += `
        <tr>
          <td>#${l.id}</td>
          <td><img src="${l.image_url}" style="width: 40px; height: 40px; border-radius: 6px; object-fit: cover;"></td>
          <td><strong>${l.predicted_food}</strong></td>
          <td><span class="badge badge-success">${l.confidence_score}</span></td>
          <td><code>${l.latency_ms}</code></td>
          <td>${statusBadge}</td>
          <td><small class="text-muted">${l.created_at}</small></td>
        </tr>
      `;
    });
  } catch (e) {
    tbody.innerHTML = '<tr><td colspan="7" class="text-danger">Lỗi tải nhật ký</td></tr>';
  }
}

// ================= 7. QUẢN LÝ & ĐÁNH GIÁ MÔ HÌNH AI =================
async function loadAIModelsTable() {
  const tbody = document.getElementById('ai-models-tbody');
  if (!tbody) return;
  const res = await fetch(`${API_BASE}/admin/ai-models`, {
    headers: { 'Authorization': `Bearer ${authToken}` }
  });
  const models = await res.json();
  tbody.innerHTML = '';
  models.forEach(m => {
    tbody.innerHTML += `
      <tr>
        <td><strong>${m.model_name}</strong></td>
        <td><span class="badge badge-secondary">${m.architecture}</span></td>
        <td><code>${m.version}</code></td>
        <td><strong>${(m.accuracy_top1 * 100).toFixed(1)}%</strong></td>
        <td>${(m.accuracy_top3 * 100).toFixed(1)}%</td>
        <td>${m.size_mb} MB</td>
        <td>
          ${m.is_active
        ? '<span class="badge badge-success"><i class="fas fa-check-circle"></i> Đang hoạt động</span>'
        : `<button class="btn btn-outline btn-sm" onclick="activateModel(${m.id})">Kích hoạt</button>`}
        </td>
      </tr>
    `;
  });
}

async function activateModel(modelId) {
  try {
    const res = await fetch(`${API_BASE}/admin/ai-models/${modelId}/activate`, {
      method: 'POST',
      headers: { 'Authorization': `Bearer ${authToken}` }
    });
    const data = await res.json();
    showToast(data.message);
    loadAIModelsTable();
  } catch (e) {
    alert('Không thể chuyển đổi mô hình');
  }
}

function loadAIEvaluation() {
  // Render Benchmark Comparison Charts for Thesis Defense
  const ctxAcc = document.getElementById('chart-eval-accuracy');
  const ctxLat = document.getElementById('chart-eval-latency');
  if (!ctxAcc || !ctxLat) return;

  if (charts.evalAcc) charts.evalAcc.destroy();
  if (charts.evalLat) charts.evalLat.destroy();

  // Benchmark metrics from our training pipeline
  const models = ['MobileNetV3-Small', 'ResNet-18', 'EfficientNet-B0'];
  const top1Acc = [99.2, 93.1, 95.1];
  const top3Acc = [100.0, 97.8, 98.9];
  const latency = [9.37, 21.38, 23.72]; // ms on CPU
  const modelSizes = [5.89, 42.68, 15.41]; // MB

  charts.evalAcc = new Chart(ctxAcc, {
    type: 'bar',
    data: {
      labels: models,
      datasets: [
        { label: 'Độ chính xác Top-1 (%)', data: top1Acc, backgroundColor: '#28613F' },
        { label: 'Độ chính xác Top-3 (%)', data: top3Acc, backgroundColor: '#F39A35' }
      ]
    },
    options: {
      responsive: true,
      scales: { y: { min: 80, max: 100 } }
    }
  });

  charts.evalLat = new Chart(ctxLat, {
    type: 'bar',
    data: {
      labels: models,
      datasets: [
        { label: 'Độ trễ xử lý (ms/ảnh trên CPU)', data: latency, backgroundColor: '#0284C7' },
        { label: 'Dung lượng mô hình (MB)', data: modelSizes, backgroundColor: '#79543A' }
      ]
    },
    options: {
      responsive: true,
      scales: { y: { beginAtZero: true } }
    }
  });
}

// ================= 8. QUẢN LÝ NGƯỜI DÙNG & PHẢN HỒI =================
async function loadUsersTable() {
  const tbody = document.getElementById('users-tbody');
  if (!tbody) return;
  const res = await fetch(`${API_BASE}/admin/users`, {
    headers: { 'Authorization': `Bearer ${authToken}` }
  });
  const users = await res.json();
  tbody.innerHTML = '';
  users.forEach(u => {
    tbody.innerHTML += `
      <tr>
        <td>#${u.id}</td>
        <td><strong>${u.full_name}</strong></td>
        <td>${u.email}</td>
        <td><span class="badge ${u.role === 'admin' ? 'badge-warning' : 'badge-secondary'}">${u.role}</span></td>
        <td>
          <span class="badge ${u.is_active ? 'badge-success' : 'badge-danger'}">
            ${u.is_active ? 'Đang hoạt động' : 'Đã khóa'}
          </span>
        </td>
        <td><small class="text-muted">${u.created_at}</small></td>
        <td>
          <button class="btn btn-outline btn-sm" onclick="toggleUserStatus(${u.id})">
            ${u.is_active ? 'Khóa' : 'Mở khóa'}
          </button>
        </td>
      </tr>
    `;
  });
}

async function toggleUserStatus(userId) {
  try {
    const res = await fetch(`${API_BASE}/admin/users/${userId}/toggle-status`, {
      method: 'PUT',
      headers: { 'Authorization': `Bearer ${authToken}` }
    });
    if (res.ok) {
      showToast('Đã cập nhật trạng thái người dùng');
      loadUsersTable();
    }
  } catch (e) {
    alert('Không thể thay đổi trạng thái');
  }
}

async function loadFeedbacksTable() {
  const tbody = document.getElementById('feedbacks-tbody');
  if (!tbody) return;
  const res = await fetch(`${API_BASE}/feedbacks`, {
    headers: { 'Authorization': `Bearer ${authToken}` }
  });
  const fbs = await res.json();
  tbody.innerHTML = '';
  fbs.forEach(fb => {
    tbody.innerHTML += `
      <tr>
        <td>#${fb.id}</td>
        <td>${fb.food_name || 'Đánh giá chung'}</td>
        <td>⭐ ${fb.rating || 5}/5</td>
        <td>"${fb.comment}"</td>
        <td>${fb.contact_email || '-'}</td>
        <td><small class="text-muted">${fb.created_at}</small></td>
      </tr>
    `;
  });
}

// ================= TOAST HELPER =================
function showToast(message) {
  const container = document.getElementById('toast-container');
  if (!container) return;
  const toast = document.createElement('div');
  toast.className = 'toast';
  toast.innerHTML = `<i class="fas fa-check-circle"></i> ${message}`;
  container.appendChild(toast);
  setTimeout(() => toast.remove(), 3500);
}

function closeModal(id) {
  const modal = document.getElementById(id);
  if (modal) modal.style.display = 'none';
}
