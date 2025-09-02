<%@ Page Title="" Language="C#" MasterPageFile="~/Master/Site.Master" AutoEventWireup="true" 
    CodeBehind="CategoryArticles.aspx.cs" Inherits="ArticleSys.Master.CategoryArticles" %>

<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
    <link rel="stylesheet" href="../Css/CategoryArticles.css" />
        <link rel="stylesheet" href="../Css/Site.css" />
    <div class="container">
        <div class="category-list">
            <div class="head-cate">
                <h3 class="text-center mb-4">文章分类</h3>
                <div id="categoriesContainer" class="category-items">
                    <!-- 分类动态加载 -->
                </div>
            </div>
        </div>
        <div class="article-list">
            <div class="head-cate">
                <p><strong>分类:</strong> <span id="categoryName" class="h5 text-primary"></span></p>
            </div>
            <div id="articlesContainer">
                <!-- 文章动态加载 -->
            </div>
            <div class="pagination-container">
                <button id="prevPage" class="btn-pagination" type="button" onclick="changePage(-1)">上一页</button>
                <span id="pageInfo" class="page-info">第 1 页</span>
                <button id="nextPage" class="btn-pagination" type="button" onclick="changePage(1)">下一页</button>
            </div>
        </div>
    </div>

    <script src="https://code.jquery.com/jquery-3.6.0.min.js"></script>
    <script>
        let currentPage = 1;
        let totalPages = 1;
        let currentCategoryId = null;

        // 初始化页面
        $(document).ready(function () {
            initFromURLParams();
            loadCategories();
        });

        // 从URL参数初始化
        function initFromURLParams() {
            const urlParams = new URLSearchParams(window.location.search);
            currentCategoryId = urlParams.get('categoryId');
            currentPage = parseInt(urlParams.get('page')) || 1;

            if (currentCategoryId) {
                loadArticles(currentCategoryId, currentPage);
            }
        }

        // 加载分类
        function loadCategories() {
            $.ajax({
                type: "POST",
                url: "CategoryArticles.aspx/GetCategories",
                contentType: "application/json",
                success: function (response) {
                    if (response.d) {
                        const categories = response.d.map(c =>
                            `<a href="javascript:;" class="category-link ${c.Id == currentCategoryId ? 'active' : ''}" 
                              onclick="handleCategoryClick('${c.Id}')">${c.CategoryName}</a>`
                        ).join('');
                        $('#categoriesContainer').html(categories);
                    }
                }
            });
        }

        // 处理分类点击
        function handleCategoryClick(categoryId) {
            currentCategoryId = categoryId;
            currentPage = 1;
            updateURL();
            loadArticles(categoryId, 1);
        }

        // 加载文章
        function loadArticles(categoryId, page) {
            $.ajax({
                type: "POST",
                url: "CategoryArticles.aspx/GetArticlesByCategory",
                data: JSON.stringify({
                    categoryId: categoryId,
                    pageNumber: page
                }),
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                beforeSend: function () {
                    $('#articlesContainer').html('<div class="loading">加载中...</div>');
                },
                success: function (response) {
                    const result = response.d;
                    if (result.error) {
                        showError(result.error);
                        return;
                    }

                    displayContent(result);
                    updatePagination(result);
                    updateURL();
                    updateActiveCategory();
                },
                error: function (xhr) {
                    showError(`请求失败: ${xhr.statusText}`);
                }
            });
        }

        // 显示内容
        function displayContent(result) {
            $('#articlesContainer').html(result.articlesHtml);
            $('#categoryName').text(result.categoryName);
        }

        // 更新分页状态
        function updatePagination(result) {
            totalPages = result.totalPages;
            currentPage = result.currentPage;
            $('#pageInfo').text(`第 ${result.currentPage} 页 / 共 ${result.totalPages} 页`);
            $('#prevPage').prop('disabled', !result.hasPrevious);
            $('#nextPage').prop('disabled', !result.hasNext);
        }

        // 更新URL
        function updateURL() {
            const params = new URLSearchParams();
            if (currentCategoryId) params.set('categoryId', currentCategoryId);
            params.set('page', currentPage);
            window.history.replaceState(null, null, '?' + params.toString());
        }

        // 更新选中分类样式
        function updateActiveCategory() {
            $('.category-link').removeClass('active');
            $(`.category-link[onclick*=\"'${currentCategoryId}'\"]`).addClass('active');
        }

        // 分页操作
        function changePage(step) {
            const newPage = Math.max(1, Math.min(currentPage + step, totalPages));
            if (newPage !== currentPage) {
                currentPage = newPage;
                loadArticles(currentCategoryId, newPage);
            }
        }

        // 显示错误
        function showError(message) {
            $('#articlesContainer').html(`<div class="error">${message}</div>`);
            $('#categoryName').text('错误');
            $('#pageInfo').text('');
            $('#prevPage').prop('disabled', true);
            $('#nextPage').prop('disabled', true);
        }
    </script>
</asp:Content>