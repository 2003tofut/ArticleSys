<%@ Page Language="C#" AutoEventWireup="true" CodeBehind="ManageArticles.aspx.cs" Inherits="ArticleSys.ManageArticles" %>

<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="utf-8" />
    <title>管理我的文章</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="Css/ManageArticle.css" rel="stylesheet">
    <script src="https://code.jquery.com/jquery-3.6.0.min.js"></script>
    <script>
        $(document).ready(function () {
            function loadArticles(pageIndex) {
                $.ajax({
                    url: "ManageArticles.aspx/GetArticles",
                    method: "POST",
                    contentType: "application/json; charset=utf-8",
                    data: JSON.stringify({ pageIndex }),
                    dataType: "json",
                    success: function (response) {
                        if (response && response.d) {
                            $("#articleContainer").html(response.d);
                        }
                    },
                    error: function (xhr, status, error) {
                        console.error("加载文章失败:", error);
                    }
                });
            }

            loadArticles(1);

            window.editArticle = function (articleId) {
                window.location.href = `EditArticle.aspx?ArticleId=${articleId}`;
            };

            window.deleteArticle = function (articleId) {
                if (confirm("确定要删除这篇文章吗？关联的附件和封面图片也将被永久删除！")) {
                    $.ajax({
                        url: "ManageArticles.aspx/DeleteArticle",
                        method: "POST",
                        contentType: "application/json; charset=utf-8",
                        data: JSON.stringify({ articleId }),
                        dataType: "json",
                        success: function (response) {
                            if (response.d === "Success") {
                                alert("文章删除成功！");
                                loadArticles(1);
                            } else {
                                alert("删除失败：" + response.d);
                            }
                        },
                        error: function (xhr, status, error) {
                            console.error("删除文章失败:", error);
                        }
                    });
                }
            };

            $(document).on("click", ".page-link", function (e) {
                e.preventDefault();
                const pageIndex = $(this).data("page");
                if (pageIndex) {
                    loadArticles(pageIndex);
                }
            });
        });
    </script>
</head>
<body>
    <div class="container mt-4">
        <h2 class="title">管理我的文章</h2>
        <a href="../Master/Default.aspx" class="btn btn-secondary mb-3">返回首页</a>
        <div id="articleContainer">
            <!-- 动态加载文章和分页 -->
        </div>
    </div>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
