<%@ Page Language="C#" AutoEventWireup="true" CodeBehind="Favorite.aspx.cs" Inherits="ArticleSys.Favorite" %>

<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="utf-8" />
    <title>管理我的收藏</title>
    <link href="Css/Favorite.css" rel="stylesheet">
    <script src="https://code.jquery.com/jquery-3.6.0.min.js"></script>
    <script>
        $(document).ready(function () {
            // 加载收藏列表
            function loadFavorites(pageIndex) {
                $.ajax({
                    url: "Favorite.aspx/GetFavorites",
                    method: "POST",
                    contentType: "application/json; charset=utf-8",
                    data: JSON.stringify({ pageIndex: pageIndex }),
                    dataType: "json",
                    cache: false, // 强制不使用缓存
                    success: function (response) {
                        if (response && response.d) {
                            $("#favoritesContainer").html(response.d);
                        }
                    },
                    error: function (xhr, status, error) {
                        console.error("加载收藏失败:", error);
                    }
                });
            }
            loadFavorites(1); // 初次加载收藏列表
            // 取消收藏并删除该项
            window.removeFavorite = function (articleId) {
                if (confirm("确定要移除这篇文章的收藏吗？")) {
                    $.ajax({
                        url: "Favorite.aspx/RemoveFavorite",
                        method: "POST",
                        contentType: "application/json; charset=utf-8",
                        data: JSON.stringify({ articleId: articleId }),
                        dataType: "json",
                        cache: false // 防止缓存
                    }).done(function (response) {
                        if (response.d === "Success") {
                            alert("收藏移除成功！");
                            $("#favorite-item-" + articleId).fadeOut(300, function () {
                                $(this).remove();
                            });
                        } else {
                            alert("移除失败：" + response.d);
                        }
                    }).fail(function (xhr, status, error) {
                        console.error("移除收藏失败:", error);
                    });
                }
            };
            $(document).on("click", ".page-link", function (e) {
                e.preventDefault();
                const pageIndex = $(this).data("page");
                if (pageIndex) {
                    loadFavorites(pageIndex);
                }
            });
        });
    </script>
</head>
<body>
    <div class="container">
        <header>
            <h2>管理我的收藏</h2>
            <a href="../Master/Default.aspx" class="btn-back">返回首页</a>
        </header>
        <div id="favoritesContainer">
            <!-- 动态加载收藏的文章和分页 -->
        </div>
    </div>
</body>
</html>
