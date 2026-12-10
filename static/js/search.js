document.addEventListener('DOMContentLoaded', function() {
    const searchInput = document.querySelector('.header-search input[type="search"]');
    const searchResults = document.getElementById('search-results');

    if (!searchInput) return;

    // Create search results dropdown if not exists
    if (!searchResults) {
        const dropdown = document.createElement('div');
        dropdown.id = 'search-results';
        dropdown.className = 'search-results-dropdown';
        dropdown.style.display = 'none';
        searchInput.parentElement.appendChild(dropdown);
    }

    let debounceTimer;
    const DEBOUNCE_DELAY = 300;

    searchInput.addEventListener('input', function(e) {
        clearTimeout(debounceTimer);

        const query = e.target.value.trim();
        const resultsDropdown = document.getElementById('search-results');

        if (query.length < 2) {
            resultsDropdown.style.display = 'none';
            return;
        }

        debounceTimer = setTimeout(function() {
            fetch(`/api/search/?q=${encodeURIComponent(query)}`)
                .then(response => response.json())
                .then(data => {
                    if (data.results && data.results.length > 0) {
                        const html = data.results.map(result => `
                            <a href="/questions/${result.id}/" class="search-result-item">
                                <div class="search-result-title">${escapeHtml(result.title)}</div>
                            </a>
                        `).join('');

                        resultsDropdown.innerHTML = html;
                        resultsDropdown.style.display = 'block';
                    } else {
                        resultsDropdown.innerHTML = '<div class="search-result-empty">Ничего не найдено</div>';
                        resultsDropdown.style.display = 'block';
                    }
                })
                .catch(error => {
                    console.error('Search error:', error);
                });
        }, DEBOUNCE_DELAY);
    });

    // Hide dropdown when clicking outside
    document.addEventListener('click', function(e) {
        if (!searchInput.parentElement.contains(e.target)) {
            document.getElementById('search-results').style.display = 'none';
        }
    });
});

function escapeHtml(text) {
    const map = {
        '&': '&amp;',
        '<': '&lt;',
        '>': '&gt;',
        '"': '&quot;',
        "'": '&#039;'
    };
    return text.replace(/[&<>"']/g, m => map[m]);
}
