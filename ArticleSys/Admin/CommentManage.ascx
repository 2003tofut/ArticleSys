<%@ Control Language="C#" AutoEventWireup="true" CodeBehind="CommentManage.ascx.cs" Inherits="ArticleSys.Admin.CommentManage" %>
<div class="module">
    <h3 class="mb-4">评论管理</h3>
    <table id="articleCommentsTable" class="table table-hover">
        <thead class="table-light">
            <tr>
                <th>文章标题</th>
                <th>作者</th>
                <th>评论数</th>
                <th style="width:120px">操作</th>
            </tr>
        </thead>
        <tbody></tbody>
    </table>
    <div id="commentsArticlesPagination"></div>
</div>
<script type="text/javascript">
    $(document).ready(function () {
        loadArticlesForComments(1);
    });

    function loadArticlesForComments(pageIndex) {
        $.ajax({
            type: "POST",
            url: "AdminManage.aspx/GetArticlesWithCommentCountPaged",
            data: JSON.stringify({ pageIndex: pageIndex }),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            success: function (response) {
                var result = response.d;
                if (!result) {
                    $("#articleCommentsTable tbody").html("");
                    $("#commentsArticlesPagination").html("");
                    return;
                }
                var articles = result.Data;
                var currentPage = result.CurrentPage;
                var totalPages = result.TotalPages;
                var html = "";
                $.each(articles, function (i, a) {
                    html += "<tr>" +
                                "<td>" + a.Title + "</td>" +
                                "<td>" + a.AuthorName + "</td>" +
                                "<td>" + a.CommentCount + "</td>" +
                                "<td>" +
                                    "<button class='btn btn-sm btn-primary' onclick='toggleComments(" + a.Id + ", 1)'>查看评论</button>" +
                                "</td>" +
                            "</tr>" +
                            "<tr style='display:none;' id='commentsRow_" + a.Id + "'>" +
                                "<td colspan='4'><div id='commentsContainer_" + a.Id + "'></div></td>" +
                            "</tr>";
                });
                $("#articleCommentsTable tbody").html(html);
                var paginationHtml = buildPagination("loadArticlesForComments", currentPage, totalPages);
                $("#commentsArticlesPagination").html(paginationHtml);
            },
            error: function () {
                alert("加载评论文章失败");
            }
        });
    }

    function toggleComments(articleId, pageIndex) {
        var $row = $("#commentsRow_" + articleId);
        if ($row.is(":visible")) {
            $row.hide();
        } else {
            $row.show();
            loadCommentsByArticle(articleId, pageIndex);
        }
    }

    function loadCommentsByArticle(articleId, pageIndex) {
        $.ajax({
            type: "POST",
            url: "AdminManage.aspx/GetCommentsByArticleIdPaged",
            data: JSON.stringify({ articleId: articleId, pageIndex: pageIndex }),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            success: function (response) {
                var result = response.d;
                if (!result || !result.Data || result.Data.length === 0) {
                    $("#commentsContainer_" + articleId).html("<p>暂无评论</p>");
                    return;
                }
                var comments = result.Data;
                var html = "<table class='table table-hover'><thead><tr><th>评论内容</th><th>评论用户</th><th style='width:180px;'>评论时间</th><th style='width:100px;'>操作</th></tr></thead><tbody>";
                $.each(comments, function (i, c) {
                    html += "<tr>" +
                                "<td>" + c.Content + "</td>" +
                                "<td>" + (c.CommentUserName || "") + "</td>" +
                                "<td>" + formatJsonDate(c.CommentDate) + "</td>" +
                                "<td><button class='btn btn-sm btn-danger' onclick='deleteComment(" + c.Id + ", " + articleId + ")'>删除</button></td>" +
                            "</tr>";
                });
                html += "</tbody></table>";
                $("#commentsContainer_" + articleId).html(html);
            },
            error: function () {
                alert("加载评论失败");
            }
        });
    }

    function formatJsonDate(jsonDate) {
        if (typeof jsonDate === "string" && jsonDate.indexOf("/Date(") === 0) {
            var timestamp = parseInt(jsonDate.replace(/\/Date\((\d+)\)\//, '$1'));
            return new Date(timestamp).toLocaleString();
        }
        if (jsonDate) return new Date(jsonDate).toLocaleString();
        return "";
    }

    function buildPagination(funcName, currentPage, totalPages) {
        if (totalPages <= 1) return "";
        var startPage = currentPage - 2;
        if (startPage < 1) startPage = 1;
        var endPage = startPage + 4;
        if (endPage > totalPages) {
            endPage = totalPages;
            startPage = Math.max(1, endPage - 4);
        }
        var html = "<div class='pagination'>";
        if (currentPage > 1) {
            html += "<a href='#' class='page-link' onclick='" + funcName + "(" + (currentPage - 1) + ")'>上一页</a>";
        }
        for (var i = startPage; i <= endPage; i++) {
            if (i === currentPage) {
                html += "<span class='current-page'>" + i + "</span>";
            } else {
                html += "<a href='#' class='page-link' onclick='" + funcName + "(" + i + ")'>" + i + "</a>";
            }
        }
        if (currentPage < totalPages) {
            html += "<a href='#' class='page-link' onclick='" + funcName + "(" + (currentPage + 1) + ")'>下一页</a>";
        }
        html += "</div>";
        return html;
    }

    function deleteComment(commentId, articleId) {
        if (!confirm("确定删除此评论吗？")) return;
        $.ajax({
            type: "POST",
            url: "AdminManage.aspx/DeleteComment",
            data: JSON.stringify({ id: commentId }),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            success: function (response) {
                if (response.d) {
                    alert("评论删除成功");
                    loadCommentsByArticle(articleId, 1);
                } else {
                    alert("评论删除失败");
                }
            },
            error: function () {
                alert("请求出错");
            }
        });
    }
</script>
