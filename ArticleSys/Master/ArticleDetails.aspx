<%@ Page Title="" Language="C#" MasterPageFile="~/Master/Site.Master" AutoEventWireup="true" CodeBehind="ArticleDetails.aspx.cs" Inherits="ArticleSys.Master.ArticleDetails" %>

<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
    <link rel="stylesheet" href="../Css/ArticleDetails.css" />

    <div class="container content-container">
        <!-- 文章标题 -->
        <div class="article-title">
            <h2 id="articleTitle">加载中...</h2>
        </div>
        <!-- 图片展示 -->
        <div class="article-image" id="articleImage" style="display: none;">
            <img src="" alt="文章图片" class="img-fluid" />
        </div>
        <!-- 文章内容 -->
        <div class="article-content">
            <div id="articleContent">加载中...</div>
        </div>
        <!-- 作者和发布时间 -->
        <small class="text-muted">发布于: <span id="publishDate">加载中...</span> 用户： <span id="author">加载中...</span>
        </small>

        <!-- 收藏按钮 -->
        <div class="mt-4">
            <button id="favoriteButton" class="btn btn-primary">收藏这篇文章</button>
        </div>

        <!-- 发表评论 -->
        <div class="mt-4">
            <h3>发表评论</h3>
            <textarea id="commentInput" class="comment-input" rows="3"></textarea>
            <button id="submitCommentButton" class="btn-submit-comment">提交评论</button>
        </div>
        <!-- 评论列表 -->
        <div class="mt-4">
            <h3>评论</h3>
            <div id="commentsContainer" class="comments-list">加载中...</div>
        </div>
    </div>
    <script src="https://code.jquery.com/jquery-3.6.0.min.js"></script>
    <script>
        const articleId = new URLSearchParams(window.location.search).get("ArticleId");

        function loadArticleDetails() {
            $.ajax({
                type: "POST",
                url: "ArticleDetails.aspx/GetArticleDetails",
                data: JSON.stringify({ articleId: parseInt(articleId) }),
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    if (response && response.d) {
                        $("#articleTitle").text(response.d.title || "文章未找到");
                        $("#articleContent").html(response.d.content || "无内容"); // 支持富文本显示
                        $("#publishDate").text(response.d.publishDate || "未知时间");
                        $("#author").text(response.d.author || "未知作者");

                        // 显示文章图片
                        if (response.d.coverImage) {
                            $("#articleImage img").attr("src", response.d.coverImage).parent().show();
                        }

                        // 如果有附件路径，显示附件下载按钮，并提取附件文件名
                        if (response.d.attachmentPath) {
                            var fileName = response.d.attachmentPath.substring(response.d.attachmentPath.lastIndexOf('/') + 1);
                            $("#articleContent").append(
                                '<div class="attachment mt-3">' +
                                '<a id="downloadAttachment" href="' + response.d.attachmentPath + '" download class="btn btn-success">下载附件 (' + fileName + ')</a>' +
                                '</div>'
                            );
                        }
                    }
                },
                error: function () {
                    $("#articleTitle").text("文章详情加载失败");
                    $("#articleContent").text("无法加载文章内容");
                    $("#publishDate").text("未知时间");
                    $("#author").text("未知作者");
                },
            });

            // 检查用户是否已经收藏
            $.ajax({
                type: "POST",
                url: "ArticleDetails.aspx/CheckFavoriteStatus",
                data: JSON.stringify({ articleId: parseInt(articleId) }),
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    if (response.d === "AlreadyFavorited") {
                        $("#favoriteButton").text("已收藏");
                    } else {
                        $("#favoriteButton").text("收藏这篇文章");
                    }
                },
                error: function () {
                    $("#favoriteButton").text("收藏这篇文章");
                },
            });
        }


        function loadComments() {
            $.ajax({
                type: "POST",
                url: "ArticleDetails.aspx/GetComments",
                data: JSON.stringify({ articleId: parseInt(articleId) }),
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    if (response && response.d) {
                        $("#commentsContainer").html(response.d); // 更新评论列表
                    } else {
                        $("#commentsContainer").html("<p>暂无评论</p>");
                    }
                },
                error: function () {
                    $("#commentsContainer").html("<p>评论加载失败，请稍后再试！</p>");
                },
            });
        }

        function submitComment() {
            const content = $("#commentInput").val();
            if (!content.trim()) {
                alert("评论内容不能为空！");
                return;
            }

            $.ajax({
                type: "POST",
                url: "ArticleDetails.aspx/SubmitComment",
                data: JSON.stringify({ content: content, articleId: parseInt(articleId) }),
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    if (response.d === "Success") {
                        $("#commentInput").val(""); // 清空评论框
                        loadComments(); // 重新加载评论
                    } else if (response.d === "RedirectToLogin") {
                        alert("请先登录后再发表评论！");
                        window.location.href = "/Login.aspx"; // 跳转到登录页面
                    } else {
                        alert("发表评论失败，请稍后再试！");
                    }
                },
                error: function () {
                    alert("请求失败，请稍后重试！");
                },
            });
        }

        function toggleFavorite() {
            $.ajax({
                type: "POST",
                url: "ArticleDetails.aspx/ToggleFavorite",
                data: JSON.stringify({ articleId: parseInt(articleId) }),
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    if (response.d === "Added") {
                        alert("收藏成功！");
                        $("#favoriteButton").text("已收藏");
                    } else if (response.d === "Removed") {
                        alert("已取消收藏！");
                        $("#favoriteButton").text("收藏这篇文章");
                    } else {
                        alert("收藏失败，请稍后再试！");
                    }
                },
                error: function () {
                    alert("请求失败，请稍后重试！");
                },
            });
        }

        $(document).ready(function () {
            loadArticleDetails();
            loadComments();

            $("#submitCommentButton").on("click", function (event) {
                event.preventDefault();
                submitComment();
            });

            $("#favoriteButton").on("click", function (event) {
                event.preventDefault();
                event.stopPropagation();
                toggleFavorite();
            });
        });
    </script>
</asp:Content>
