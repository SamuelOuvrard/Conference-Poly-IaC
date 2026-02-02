/**
 * Spin Wheel Contest Application - Main JavaScript
 * 
 * This file contains all the frontend logic for the spin wheel contest application:
 * - API client functions for backend communication
 * - Name management UI logic
 * - CSV upload and parsing
 * - Spin wheel visualization and animation
 * - Winner selection and display
 */

// ============================================
// Application State
// ============================================

const appState = {
    names: [],              // Array of name objects from API
    isLoading: false,       // Loading state for API calls
    isSpinning: false,      // Spinning state for wheel
    selectedWinner: null,   // Current winner after spin
    currentRotation: 0      // Current wheel rotation in degrees
};

// ============================================
// Utility Functions
// ============================================

/**
 * Display a toast notification
 * @param {string} message - The message to display
 * @param {string} type - The type of toast (success, error, warning, info)
 */
function showToast(message, type = 'info') {
    const container = document.getElementById('toast-container');
    const toast = document.createElement('div');
    toast.className = `toast toast-${type}`;
    
    toast.innerHTML = `
        <span class="toast-message">${message}</span>
        <button class="toast-close" aria-label="Close notification">&times;</button>
    `;
    
    container.appendChild(toast);
    
    // Auto-remove after 5 seconds
    setTimeout(() => {
        toast.style.animation = 'toastSlideIn 0.3s ease-out reverse';
        setTimeout(() => toast.remove(), 300);
    }, 5000);
    
    // Remove on close button click
    toast.querySelector('.toast-close').addEventListener('click', () => {
        toast.style.animation = 'toastSlideIn 0.3s ease-out reverse';
        setTimeout(() => toast.remove(), 300);
    });
}

/**
 * Sleep utility for retry delays
 * @param {number} ms - Milliseconds to sleep
 */
function sleep(ms) {
    return new Promise(resolve => setTimeout(resolve, ms));
}

// ============================================
// API Client Functions
// ============================================

/**
 * Make an API request with retry logic and error handling
 * @param {string} url - The full URL to request
 * @param {object} options - Fetch options
 * @returns {Promise<object>} - The response data
 */
async function apiRequest(url, options = {}) {
    const { retryAttempts, retryDelay } = config.requestConfig;
    let lastError;
    
    for (let attempt = 0; attempt < retryAttempts; attempt++) {
        try {
            const response = await fetch(url, {
                ...options,
                headers: {
                    'Content-Type': 'application/json',
                    ...options.headers
                }
            });
            
            // Parse response body
            const data = await response.json();
            
            // Check if response is successful
            if (!response.ok) {
                throw new Error(data.error || `HTTP error! status: ${response.status}`);
            }
            
            return data;
        } catch (error) {
            lastError = error;
            console.error(`API request attempt ${attempt + 1} failed:`, error);
            
            // Don't retry on client errors (4xx)
            if (error.message.includes('4')) {
                throw error;
            }
            
            // Wait before retrying (exponential backoff)
            if (attempt < retryAttempts - 1) {
                await sleep(retryDelay * Math.pow(2, attempt));
            }
        }
    }
    
    // All retries failed
    throw lastError;
}

/**
 * Add a new name to the database
 * @param {string} name - The participant name to add
 * @returns {Promise<object>} - The created name record
 */
async function addName(name) {
    const url = `${config.apiBaseUrl}${config.endpoints.addName}`;
    return await apiRequest(url, {
        method: 'POST',
        body: JSON.stringify({ name: name.trim() })
    });
}

/**
 * Delete a name from the database
 * @param {string} id - The ID of the name to delete
 * @returns {Promise<object>} - The deletion response
 */
async function deleteName(id) {
    const url = `${config.apiBaseUrl}${config.endpoints.deleteName}/${id}`;
    return await apiRequest(url, {
        method: 'DELETE'
    });
}

/**
 * List all names from the database
 * @returns {Promise<Array>} - Array of name records
 */
async function listNames() {
    const url = `${config.apiBaseUrl}${config.endpoints.listNames}`;
    return await apiRequest(url, {
        method: 'GET'
    });
}

/**
 * Upload CSV content to the database
 * @param {string} csvContent - The CSV file content as a string
 * @returns {Promise<object>} - The upload response with count
 */
async function uploadCSV(csvContent) {
    const url = `${config.apiBaseUrl}${config.endpoints.uploadCSV}`;
    return await apiRequest(url, {
        method: 'POST',
        body: JSON.stringify({ csv_content: csvContent })
    });
}

// ============================================
// Name Management Functions
// ============================================

/**
 * Load and display all names from the database
 */
async function loadNames() {
    try {
        // Show loading spinner
        document.getElementById('loading-names').style.display = 'flex';
        appState.isLoading = true;
        
        // Fetch names from API
        const names = await listNames();
        appState.names = names;
        
        // Update UI
        renderNamesList();
        updateParticipantCount();
        updateSpinButton();
        updateWheel();
        
    } catch (error) {
        console.error('Error loading names:', error);
        showToast('Failed to load participants. Please try again.', 'error');
    } finally {
        // Hide loading spinner
        document.getElementById('loading-names').style.display = 'none';
        appState.isLoading = false;
    }
}

/**
 * Render the names list in the UI
 */
function renderNamesList() {
    const namesList = document.getElementById('names-list');
    const emptyMessage = document.getElementById('empty-list-message');
    
    // Clear existing list
    namesList.innerHTML = '';
    
    if (appState.names.length === 0) {
        emptyMessage.style.display = 'block';
        namesList.style.display = 'none';
    } else {
        emptyMessage.style.display = 'none';
        namesList.style.display = 'grid';
        
        // Render each name
        appState.names.forEach(nameRecord => {
            const li = document.createElement('li');
            li.className = 'name-item';
            li.innerHTML = `
                <span class="name-text">${escapeHtml(nameRecord.name)}</span>
                <button class="delete-btn" data-id="${nameRecord.id}" aria-label="Delete ${escapeHtml(nameRecord.name)}">
                    Delete
                </button>
            `;
            namesList.appendChild(li);
        });
        
        // Add event listeners to delete buttons
        document.querySelectorAll('.delete-btn').forEach(btn => {
            btn.addEventListener('click', (e) => {
                const id = e.target.getAttribute('data-id');
                handleDeleteName(id);
            });
        });
    }
}

/**
 * Update the participant count display
 */
function updateParticipantCount() {
    document.getElementById('participant-count').textContent = appState.names.length;
}

/**
 * Handle adding a new name
 */
async function handleAddName() {
    const input = document.getElementById('name-input');
    const name = input.value.trim();
    
    // Validate input
    if (!name) {
        showToast('Please enter a name', 'warning');
        return;
    }
    
    if (name.length > config.settings.maxNameLength) {
        showToast(`Name must be ${config.settings.maxNameLength} characters or less`, 'warning');
        return;
    }
    
    try {
        // Add name via API
        await addName(name);
        
        // Clear input
        input.value = '';
        
        // Reload names
        await loadNames();
        
        showToast(`Added "${name}" successfully`, 'success');
    } catch (error) {
        console.error('Error adding name:', error);
        showToast('Failed to add name. Please try again.', 'error');
    }
}

/**
 * Handle deleting a name
 * @param {string} id - The ID of the name to delete
 */
async function handleDeleteName(id) {
    try {
        // Find the name for confirmation
        const nameRecord = appState.names.find(n => n.id === id);
        const name = nameRecord ? nameRecord.name : 'this participant';
        
        // Delete via API
        await deleteName(id);
        
        // Reload names
        await loadNames();
        
        showToast(`Removed "${name}" successfully`, 'success');
    } catch (error) {
        console.error('Error deleting name:', error);
        showToast('Failed to delete name. Please try again.', 'error');
    }
}

/**
 * Escape HTML to prevent XSS
 * @param {string} text - The text to escape
 * @returns {string} - The escaped text
 */
function escapeHtml(text) {
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
}

// ============================================
// CSV Upload Functions
// ============================================

/**
 * Parse CSV content and return array of names
 * @param {string} csvContent - The CSV file content
 * @returns {Array<string>} - Array of parsed names
 */
function parseCSV(csvContent) {
    const lines = csvContent.split('\n').map(line => line.trim()).filter(line => line);
    
    if (lines.length === 0) {
        throw new Error('CSV file is empty');
    }
    
    // Check header
    const header = lines[0].toLowerCase();
    if (header !== 'name') {
        throw new Error('CSV must have a header row with "Name"');
    }
    
    // Extract names (skip header)
    const names = lines.slice(1).map(line => line.trim()).filter(line => line);
    
    if (names.length === 0) {
        throw new Error('CSV file contains no names');
    }
    
    if (names.length > config.settings.maxCSVNames) {
        throw new Error(`CSV file contains too many names (max ${config.settings.maxCSVNames})`);
    }
    
    return names;
}

/**
 * Handle CSV file selection
 */
function handleCSVFileSelect() {
    const fileInput = document.getElementById('csv-file-input');
    const uploadBtn = document.getElementById('upload-csv-btn');
    const previewContainer = document.getElementById('csv-preview-container');
    const preview = document.getElementById('csv-preview');
    const previewCount = document.getElementById('preview-count');
    const errorDiv = document.getElementById('csv-error');
    const successDiv = document.getElementById('csv-success');
    
    // Hide previous messages
    errorDiv.style.display = 'none';
    successDiv.style.display = 'none';
    
    const file = fileInput.files[0];
    
    if (!file) {
        uploadBtn.disabled = true;
        previewContainer.style.display = 'none';
        return;
    }
    
    // Check file size
    if (file.size > config.settings.maxCSVSize) {
        errorDiv.textContent = `File is too large (max ${config.settings.maxCSVSize / 1024 / 1024}MB)`;
        errorDiv.style.display = 'block';
        uploadBtn.disabled = true;
        previewContainer.style.display = 'none';
        return;
    }
    
    // Read file
    const reader = new FileReader();
    reader.onload = (e) => {
        try {
            const csvContent = e.target.result;
            const names = parseCSV(csvContent);
            
            // Store for upload
            fileInput.dataset.csvContent = csvContent;
            
            // Show preview
            preview.innerHTML = names.map(name => `<div>• ${escapeHtml(name)}</div>`).join('');
            previewCount.textContent = names.length;
            previewContainer.style.display = 'block';
            uploadBtn.disabled = false;
            
        } catch (error) {
            errorDiv.textContent = error.message;
            errorDiv.style.display = 'block';
            uploadBtn.disabled = true;
            previewContainer.style.display = 'none';
        }
    };
    
    reader.onerror = () => {
        errorDiv.textContent = 'Failed to read file';
        errorDiv.style.display = 'block';
        uploadBtn.disabled = true;
        previewContainer.style.display = 'none';
    };
    
    reader.readAsText(file);
}

/**
 * Handle CSV upload
 */
async function handleCSVUpload() {
    const fileInput = document.getElementById('csv-file-input');
    const uploadBtn = document.getElementById('upload-csv-btn');
    const errorDiv = document.getElementById('csv-error');
    const successDiv = document.getElementById('csv-success');
    const previewContainer = document.getElementById('csv-preview-container');
    
    const csvContent = fileInput.dataset.csvContent;
    
    if (!csvContent) {
        showToast('Please select a CSV file first', 'warning');
        return;
    }
    
    try {
        // Disable button during upload
        uploadBtn.disabled = true;
        uploadBtn.textContent = 'Uploading...';
        
        // Hide previous messages
        errorDiv.style.display = 'none';
        successDiv.style.display = 'none';
        
        // Upload CSV
        const result = await uploadCSV(csvContent);
        
        // Show success message
        successDiv.textContent = `Successfully uploaded ${result.count} names!`;
        successDiv.style.display = 'block';
        showToast(`Uploaded ${result.count} names successfully`, 'success');
        
        // Clear file input and preview
        fileInput.value = '';
        delete fileInput.dataset.csvContent;
        previewContainer.style.display = 'none';
        
        // Reload names
        await loadNames();
        
    } catch (error) {
        console.error('Error uploading CSV:', error);
        errorDiv.textContent = error.message || 'Failed to upload CSV. Please try again.';
        errorDiv.style.display = 'block';
        showToast('Failed to upload CSV', 'error');
    } finally {
        uploadBtn.disabled = false;
        uploadBtn.textContent = 'Upload CSV';
    }
}

// ============================================
// Spin Wheel Functions
// ============================================

/**
 * Update the spin button state based on available names
 */
function updateSpinButton() {
    const spinBtn = document.getElementById('spin-btn');
    const spinMessage = document.getElementById('spin-message');
    
    if (appState.names.length === 0) {
        spinBtn.disabled = true;
        spinMessage.textContent = 'Add participants to enable spinning';
    } else if (appState.isSpinning) {
        spinBtn.disabled = true;
        spinMessage.textContent = 'Spinning...';
    } else {
        spinBtn.disabled = false;
        spinMessage.textContent = `Ready to spin with ${appState.names.length} participant${appState.names.length !== 1 ? 's' : ''}`;
    }
}

/**
 * Draw the wheel on the canvas
 */
function updateWheel() {
    const canvas = document.getElementById('wheel-canvas');
    const ctx = canvas.getContext('2d');
    const centerX = canvas.width / 2;
    const centerY = canvas.height / 2;
    const radius = canvas.width / 2 - 10;
    
    // Clear canvas
    ctx.clearRect(0, 0, canvas.width, canvas.height);
    
    if (appState.names.length === 0) {
        // Draw empty wheel
        ctx.beginPath();
        ctx.arc(centerX, centerY, radius, 0, 2 * Math.PI);
        ctx.fillStyle = '#e5e7eb';
        ctx.fill();
        ctx.strokeStyle = '#9ca3af';
        ctx.lineWidth = 2;
        ctx.stroke();
        
        // Draw text
        ctx.fillStyle = '#6b7280';
        ctx.font = '20px sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText('No Participants', centerX, centerY);
        return;
    }
    
    // Calculate angle for each segment
    const anglePerSegment = (2 * Math.PI) / appState.names.length;
    
    // Color palette for segments
    const colors = [
        '#3b82f6', '#10b981', '#f59e0b', '#ef4444', '#8b5cf6',
        '#ec4899', '#14b8a6', '#f97316', '#06b6d4', '#84cc16'
    ];
    
    // Draw segments
    appState.names.forEach((nameRecord, index) => {
        const startAngle = index * anglePerSegment - Math.PI / 2;
        const endAngle = startAngle + anglePerSegment;
        
        // Draw segment
        ctx.beginPath();
        ctx.moveTo(centerX, centerY);
        ctx.arc(centerX, centerY, radius, startAngle, endAngle);
        ctx.closePath();
        ctx.fillStyle = colors[index % colors.length];
        ctx.fill();
        ctx.strokeStyle = '#ffffff';
        ctx.lineWidth = 2;
        ctx.stroke();
        
        // Draw text
        ctx.save();
        ctx.translate(centerX, centerY);
        ctx.rotate(startAngle + anglePerSegment / 2);
        ctx.textAlign = 'right';
        ctx.textBaseline = 'middle';
        ctx.fillStyle = '#ffffff';
        ctx.font = 'bold 14px sans-serif';
        
        // Truncate long names
        let displayName = nameRecord.name;
        if (displayName.length > 15) {
            displayName = displayName.substring(0, 12) + '...';
        }
        
        ctx.fillText(displayName, radius - 20, 0);
        ctx.restore();
    });
    
    // Draw center circle
    ctx.beginPath();
    ctx.arc(centerX, centerY, 30, 0, 2 * Math.PI);
    ctx.fillStyle = '#ffffff';
    ctx.fill();
    ctx.strokeStyle = '#9ca3af';
    ctx.lineWidth = 3;
    ctx.stroke();
}

/**
 * Spin the wheel and select a winner
 */
async function spinWheel() {
    if (appState.names.length === 0 || appState.isSpinning) {
        return;
    }
    
    // Hide previous winner
    document.getElementById('winner-display').style.display = 'none';
    
    // Set spinning state
    appState.isSpinning = true;
    updateSpinButton();
    
    const canvas = document.getElementById('wheel-canvas');
    
    // Calculate random rotation
    const minRotations = config.settings.spinRotations;
    const extraRotation = Math.random() * 360;
    const totalRotation = (minRotations * 360) + extraRotation;
    
    // Apply rotation animation
    canvas.style.transition = `transform ${config.settings.spinDuration}ms cubic-bezier(0.17, 0.67, 0.12, 0.99)`;
    appState.currentRotation += totalRotation;
    canvas.style.transform = `rotate(${appState.currentRotation}deg)`;
    
    // Wait for animation to complete
    await sleep(config.settings.spinDuration);
    
    // Calculate winner based on final position
    // The wheel rotates clockwise, and the pointer is at the top (12 o'clock / 0 degrees)
    // Segments are drawn starting at index 0 at the top (-90 degrees in canvas coords)
    // After rotation, we need to find which segment is now at the top
    const normalizedRotation = appState.currentRotation % 360;
    const anglePerSegment = 360 / appState.names.length;
    
    // Since the wheel rotates clockwise and index 0 starts at top:
    // - A 90° rotation brings what was at 3 o'clock (index at 90°) to the top
    // - We invert the rotation to find the original position
    const winnerIndex = Math.floor((360 - normalizedRotation) / anglePerSegment) % appState.names.length;
    
    appState.selectedWinner = appState.names[winnerIndex];
    
    // Display winner
    displayWinner();
    
    // Reset spinning state
    appState.isSpinning = false;
    updateSpinButton();
}

/**
 * Display the winner
 */
function displayWinner() {
    const winnerDisplay = document.getElementById('winner-display');
    const winnerName = document.getElementById('winner-name');
    
    winnerName.textContent = appState.selectedWinner.name;
    winnerDisplay.style.display = 'block';
    
    showToast(`🎉 Winner: ${appState.selectedWinner.name}`, 'success');
}

/**
 * Handle removing the winner from the list
 */
async function handleRemoveWinner() {
    if (!appState.selectedWinner) {
        return;
    }
    
    try {
        await deleteName(appState.selectedWinner.id);
        await loadNames();
        
        document.getElementById('winner-display').style.display = 'none';
        appState.selectedWinner = null;
        
        showToast('Winner removed from the list', 'success');
    } catch (error) {
        console.error('Error removing winner:', error);
        showToast('Failed to remove winner. Please try again.', 'error');
    }
}

/**
 * Handle keeping the winner for the next spin
 */
function handleKeepWinner() {
    document.getElementById('winner-display').style.display = 'none';
    appState.selectedWinner = null;
    showToast('Winner kept in the list. Ready for next spin!', 'success');
}

// ============================================
// Event Listeners
// ============================================

document.addEventListener('DOMContentLoaded', () => {
    // Load initial data
    loadNames();
    
    // Name management events
    document.getElementById('add-name-btn').addEventListener('click', handleAddName);
    document.getElementById('name-input').addEventListener('keypress', (e) => {
        if (e.key === 'Enter') {
            handleAddName();
        }
    });
    
    // CSV upload events
    document.getElementById('csv-file-input').addEventListener('change', handleCSVFileSelect);
    document.getElementById('upload-csv-btn').addEventListener('click', handleCSVUpload);
    
    // Spin wheel events
    document.getElementById('spin-btn').addEventListener('click', spinWheel);
    document.getElementById('remove-winner-btn').addEventListener('click', handleRemoveWinner);
    document.getElementById('keep-winner-btn').addEventListener('click', handleKeepWinner);
});
