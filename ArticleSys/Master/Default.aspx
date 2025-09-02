<%@ Page Language="C#" MasterPageFile="~/Master/Site.Master" AutoEventWireup="true" CodeBehind="Default.aspx.cs" Inherits="ArticleSys.Master.Default" %>

<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
    <link rel="stylesheet" type="text/css" href="../Css/Default.css" />
    <div class="carousel">
        <div class="carousel-images">
            <img src="../images/banner/1.jpg" alt="Image 1" />
            <img src="../images/banner/2.jpg" alt="Image 2" />
            <img src="../images/banner/4.jpg" alt="Image 3" />
        </div>
        <div class="carousel-indicators">
            <span class="active"></span>
            <span></span>
            <span></span>
        </div>
    </div>

    <div class="content">
        <div class="sidebar leftbar">
            <div class="sidebar-inner">
                <h4>热门文章</h4>
                <ul id="popularArticlesList">
                    <!-- 热门文章动态加载 -->
                </ul>
                <div id="noPopularArticles" style="display: none;">暂无热门文章</div>
            </div>
        </div>
        <div style="flex: 1; display: flex; flex-direction: column; max-width: 900px; margin: 0 auto; background-color: rgba(255, 255, 255, 0.5); padding: 20px; border-radius: 10px; box-shadow: 0 4px 10px rgba(0, 0, 0, 0.1);">
            <!--<div class="search-bar">
                <input type="text" id="txtSearch" class="search-box" placeholder="搜索文章" style="width: 180px;" />
                <button id="btnSearch" class="search-button" onclick="searchArticles();">搜索</button>
            </div>-->
            <div class="scrollable-list" id="searchResults">
                <!-- 搜索结果动态加载 -->
            </div>
        </div>

        <div class="sidebar rightbar">
            <div class="sidebar-inner">
                <h4>用户信息</h4>
                <div class="banner-right">
                    <span id="lblWelcome1">欢迎访问 LMZ——ArticleSys!</span>
                    <a href="#" id="lnkAdminLogin" onclick="adminLogin()">请先登录</a>
                    <a href="#" id="lnkPublishArticle" style="display: none;" onclick="publishArticle()">发布文章</a>
                    <a href="#" id="lnkAdminPanel" style="display: none;" onclick="adminPanel()">管理文章</a>
                    <a href="#" id="lnkManageOwnArticles" style="display: none;" onclick="manageOwnArticles()">管理我的文章</a>
                    <a href="#" id="Favorite" style="display: none;" onclick="FavoriteArticles()">我的收藏</a>
                    <a href="#" id="lnkLogout" style="display: none;" onclick="logout()">退出登录</a>
                </div>
                <div class="category-list">
                    <h4>文章分类快速索引</h4>
                    <ul id="categoryList">
                        <!-- 分类列表动态加载 -->
                    </ul>
                </div>
            </div>
        </div>
    </div>

    <script src="https://code.jquery.com/jquery-3.6.0.min.js"></script>
    <script>
        function loadUserInfo() {
            $.ajax({
                type: "POST",
                url: "Default.aspx/GetUserInfo",
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    if (response.d.IsLoggedIn) {
                        const username = response.d.Username;
                        const isAdmin = response.d.IsAdmin;
                        // 更新页面显示
                        document.getElementById("lblWelcome1").textContent = `欢迎, ${username}!`;
                        document.getElementById("lnkAdminLogin").style.display = "none";
                        document.getElementById("lnkLogout").style.display = "inline";
                        document.getElementById("lnkPublishArticle").style.display = "inline";

                        if (isAdmin) {
                            document.getElementById("lnkAdminPanel").style.display = "inline";
                            document.getElementById("lnkManageOwnArticles").style.display = "none";
                            document.getElementById("Favorite").style.display = "none";
                        } else {
                            document.getElementById("lnkAdminPanel").style.display = "none";
                            document.getElementById("lnkManageOwnArticles").style.display = "inline";
                            document.getElementById("Favorite").style.display = "inline";
                        }
                    } else {
                        // 未登录时的默认显示
                        document.getElementById("lblWelcome1").textContent = "欢迎访问 LMZ——ArticleSys!";
                        document.getElementById("lnkAdminLogin").style.display = "inline";
                        document.getElementById("lnkPublishArticle").style.display = "none";
                        document.getElementById("lnkAdminPanel").style.display = "none";
                        document.getElementById("lnkManageOwnArticles").style.display = "none";
                        document.getElementById("lnkLogout").style.display = "none";
                    }
                },
                error: function (xhr, status, error) {
                    console.error("获取用户信息失败:", error);
                }
            });
        }


        // 页面加载时调用
        window.onload = function () {
            loadUserInfo();
            loadPopularArticles();
            loadCategories();
            loadAllArticles();
        };
        function adminLogin() {
            window.location.href = "/Login.aspx";
        }
        function publishArticle() {
            window.location.href = "/Master/PublishArticle.aspx";
        }
        function adminPanel() {
            window.location.href = "/AdminManage.aspx";
        }
        function manageOwnArticles() {
            window.location.href = "/ManageArticles.aspx";
        }
        function FavoriteArticles() {
            window.location.href = "/Favorite.aspx";
        }
        function logout() {
            $.ajax({
                type: "POST",
                url: "Default.aspx/Logout",
                data: '{}',
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    if (response.d === "success") {
                        window.location.href = "/Login.aspx";
                    } else {
                        alert("退出登录失败，请稍后再试。");
                    }
                },
                error: function (xhr, status, error) {
                    console.error('退出登录请求失败:', error);
                }
            });
        }

        // 加载热门文章
        function loadPopularArticles() {
            $.ajax({
                type: "POST",
                url: "Default.aspx/LoadPopularArticles",
                data: '{}',
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    if (response.d.length > 0) {
                        var html = '';
                        response.d.forEach(function (article) {
                            html += `<li><a href='/Master/ArticleDetails.aspx?ArticleId=${article.Id}'>${article.Title}</a>（评论数：${article.CommentCount}）</li>`;
                        });
                        document.getElementById('popularArticlesList').innerHTML = html;
                    } else {
                        document.getElementById('noPopularArticles').style.display = 'block';
                    }
                },
                error: function (xhr, status, error) {
                    console.error('加载热门文章失败:', error);
                }
            });
        }

        // 加载所有文章
        function loadAllArticles() {
            $.ajax({
                type: "POST",
                url: "Default.aspx/LoadAllArticles",
                data: '{}', // 可以为空对象，因为后端不需要参数
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    document.getElementById('searchResults').innerHTML = response.d;
                },
                error: function (xhr, status, error) {
                    console.error('加载所有文章失败:', error);
                }
            });
        }

        // 加载文章分类
        function loadCategories() {
            $.ajax({
                type: "POST",
                url: "Default.aspx/LoadCategories",
                data: '{}',
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    var html = '';
                    response.d.forEach(function (category) {
                        html += `<li><a href='javascript:void(0);' onclick='loadCategoryArticles(${category.Id});'>${category.CategoryName}</a></li>`;
                    });
                    document.getElementById('categoryList').innerHTML = html;
                },
                error: function (xhr, status, error) {
                    console.error('加载分类失败:', error);
                }
            });
        }

        // 加载某个分类的文章
        function loadCategoryArticles(categoryId) {
            $.ajax({
                type: "POST",
                url: "Default.aspx/LoadCategoryArticles",
                data: JSON.stringify({ categoryId: categoryId }),
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    document.getElementById('searchResults').innerHTML = response.d;
                },
                error: function (xhr, status, error) {
                    console.error('加载分类文章失败:', error);
                }
            });
        }

        //轮播图
        $(document).ready(function () {
            var currentIndex = 0; // 当前显示的图片索引
            var images = $('.carousel-images img'); // 获取所有轮播图图片
            var indicators = $('.carousel-indicators span'); // 获取轮播图的指示器
            var totalImages = images.length; // 图片总数
            var carousel = $('.carousel-images'); // 轮播图容器

            // 在最后一张后面添加第一张副本，实现无缝过渡
            var firstImage = images.first().clone(); // 获取第一张图片副本
            carousel.append(firstImage); // 把副本添加到容器的最后

            // 自动切换图片
            function switchImage() {
                currentIndex = (currentIndex + 1) % totalImages; // 循环切换，保证当前索引在 0 和 totalImages-1 之间
                updateCarousel();
            }

            // 更新轮播图显示
            function updateCarousel() {
                // 添加过渡动画
                carousel.css('transition', 'transform 0.5s ease-in-out');

                // 如果到达最后一张图片，平滑过渡到第一张
                if (currentIndex === totalImages) {
                    // 强制跳到第一张
                    carousel.css('transform', 'translateX(0%)');
                    // 延迟后，取消过渡动画，并重置索引
                    setTimeout(function () {
                        carousel.css('transition', 'none');
                        currentIndex = 0;
                        carousel.css('transform', 'translateX(0%)');
                    }, 500); // 延迟和过渡动画持续时间相同
                } else {
                    // 正常的过渡到下一张
                    carousel.css('transform', 'translateX(' + (-currentIndex * 100) + '%)');
                }

                // 更新指示器的状态
                indicators.removeClass('active');
                indicators.eq(currentIndex).addClass('active');
            }

            // 设置间隔自动切换
            var interval = setInterval(switchImage, 3000); // 每3秒切换一次

            // 点击指示器时切换图片
            indicators.click(function () {
                currentIndex = $(this).index(); // 获取点击的指示器的索引
                updateCarousel();
                clearInterval(interval); // 停止自动切换
                interval = setInterval(switchImage, 3000); // 重启自动切换
            });

            // 初始设置
            updateCarousel();
        });

    </script>
</asp:Content>
