<%@ Page Title="文章列表" Language="C#" MasterPageFile="~/Master/Site.Master" AutoEventWireup="true" CodeBehind="ArticleList.aspx.cs" Inherits="ArticleSys.Master.ArticleList" %>

<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
    <meta http-equiv="Content-Type" content="text/html; charset=utf-8" />
    <link rel="stylesheet" type="text/css" href="../Css/ArticleList.css" />
    
    <!-- 搜索框 -->
    <div class="search-bar">
        <input type="text" id="txtSearch" class="search-box" placeholder="搜索文章" />
        <button id="btnSearch" class="search-button" onclick="searchArticles(event);">搜索</button>
    </div>

    <!-- 文章列表 -->
    <div class="scrollable-list" id="searchResults">
        <!-- 文章列表将通过 JavaScript 动态加载 -->
    </div>

    <!-- 分页控制 -->
    <div class="pagination">
        <button id="btnFirst" onclick="goToFirstPage(event);" disabled>首页</button>
        <button id="btnPrevious" onclick="changePage(event, 'previous');" disabled>上一页</button>

        <div class="page-input">
            <span>第</span>
            <input type="number" id="pageInput" min="1" value="1" />
            <span>页</span>
            <span>/ 共</span>
            <span id="totalPages">1</span>
            <span>页</span>
            <button onclick="goToPage(event)">跳转</button>
        </div>

        <button id="btnNext" onclick="changePage(event, 'next');" disabled>下一页</button>
        <button id="btnLast" onclick="goToLastPage(event);" disabled>尾页</button>
    </div>

    <!-- 返回顶部按钮 -->
    <button id="backToTop" class="btn" onclick="scrollToTop(event)">
        ⬆
    </button>

    <script src="https://code.jquery.com/jquery-3.6.0.min.js"></script>
    <script type="text/javascript">
        let currentPage = 1;
        let totalPages = 1;
        let isSearching = false;
        let currentSearchQuery = '';

        // 初始化页面
        window.onload = function () {
            const urlParams = new URLSearchParams(window.location.search);
            const pageParam = urlParams.get('page');
            currentPage = pageParam ? Math.max(1, parseInt(pageParam)) : 1;
            loadArticles(currentPage);
        };

        // 输入框回车事件
        document.getElementById('pageInput').addEventListener('keypress', function (e) {
            if (e.key === 'Enter') {
                e.preventDefault();
                goToPage(e);
            }
        });

        // 通用加载文章函数
        function loadArticles(page) {
            const loader = `<div class="loading-spinner"></div>`;
            document.getElementById('searchResults').innerHTML = loader;

            const requestData = isSearching ?
                { searchQuery: currentSearchQuery } :
                { currentPage: page };

            const endpoint = isSearching ?
                'ArticleList.aspx/SearchArticles' :
                'ArticleList.aspx/LoadDefaultArticles';

            $.ajax({
                url: endpoint,
                type: 'POST',
                contentType: 'application/json; charset=utf-8',
                data: JSON.stringify(requestData),
                success: function (response) {
                    const result = JSON.parse(response.d);
                    document.getElementById('searchResults').innerHTML = result.html;
                    totalPages = result.totalPages;
                    currentPage = Math.max(1, Math.min(page, totalPages));
                    updatePaginationControls();
                    updateBrowserHistory();
                },
                error: function (xhr, status, error) {
                    console.error('加载失败:', error);
                    document.getElementById('searchResults').innerHTML = '<p>加载失败，请稍后重试</p>';
                }
            });
        }

        // 更新浏览器历史记录
        function updateBrowserHistory() {
            if (history.replaceState) {
                let url = window.location.pathname;
                if (currentPage > 1) url += `?page=${currentPage}`;
                if (isSearching) url += `${url.includes('?') ? '&' : '?'}search=${encodeURIComponent(currentSearchQuery)}`;

                window.history.replaceState({
                    page: currentPage,
                    search: currentSearchQuery
                }, document.title, url);
            }
        }

        // 分页控制函数
        function goToPage(event) {
            event.preventDefault();
            const inputPage = parseInt(document.getElementById('pageInput').value);
            if (!isNaN(inputPage) && inputPage >= 1 && inputPage <= totalPages) {
                currentPage = inputPage;
                loadArticles(currentPage);
            }
            return false;
        }

        function goToFirstPage(event) {
            event.preventDefault();
            currentPage = 1;
            loadArticles(currentPage);
        }

        function goToLastPage(event) {
            event.preventDefault();
            currentPage = totalPages;
            loadArticles(currentPage);
        }

        function changePage(event, direction) {
            event.preventDefault();
            if (direction === 'next' && currentPage < totalPages) {
                currentPage++;
            } else if (direction === 'previous' && currentPage > 1) {
                currentPage--;
            }
            loadArticles(currentPage);
        }

        // 更新分页控件状态
        function updatePaginationControls() {
            document.getElementById('btnFirst').disabled = currentPage <= 1;
            document.getElementById('btnPrevious').disabled = currentPage <= 1;
            document.getElementById('btnNext').disabled = currentPage >= totalPages;
            document.getElementById('btnLast').disabled = currentPage >= totalPages;
            document.getElementById('pageInput').value = currentPage;
            document.getElementById('totalPages').textContent = totalPages;
        }

        // 搜索功能
        function searchArticles(event) {
            event.preventDefault();
            currentSearchQuery = document.getElementById('txtSearch').value.trim();
            isSearching = currentSearchQuery !== '';

            currentPage = 1;
            loadArticles(currentPage);
        }

        // 处理浏览器前进/后退
        window.onpopstate = function (event) {
            if (event.state) {
                currentPage = event.state.page || 1;
                currentSearchQuery = event.state.search || '';
                isSearching = currentSearchQuery !== '';
                document.getElementById('txtSearch').value = currentSearchQuery;
                loadArticles(currentPage);
            }
        };

        // 返回顶部功能
        function scrollToTop(event) {
            event.preventDefault();  // 阻止默认的点击事件行为（防止页面刷新）
            $('html, body').animate({ scrollTop: 0 }, 600); // 600 毫秒平滑滚动到顶部
        }

        // 显示/隐藏返回顶部按钮
        $(window).scroll(function () {
            if ($(this).scrollTop() > 200) {
                $('#backToTop').fadeIn(); // 页面滚动超过200px时显示按钮
            } else {
                $('#backToTop').fadeOut(); // 否则隐藏按钮
            }
        });
    </script>
</asp:Content>
