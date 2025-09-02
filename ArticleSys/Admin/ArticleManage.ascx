<%@ Control Language="C#" AutoEventWireup="true" CodeBehind="ArticleManage.ascx.cs" Inherits="ArticleSys.Admin.ArticleManage" %>
<div class="module">
    <h3 class="mb-4">文章管理</h3>
    <table id="articlesTable" class="table table-hover">
        <thead class="table-light">
            <tr>
                <th>标题</th>
                <th style="width: 180px">发布时间</th>
                <th style="width: 150px">操作</th>
            </tr>
        </thead>
        <tbody></tbody>
    </table>
    <div id="articlesPagination"></div>
</div>

<script type="text/javascript">
    // 页面加载时初始化第一页数据
    $(document).ready(function () {
        loadArticles(1);
    });

    function loadArticles(pageIndex) {
        $.ajax({
            type: "POST",
            url: "AdminManage.aspx/GetArticlesPaged",
            data: JSON.stringify({ pageIndex: pageIndex }),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            success: function (response) {
                var result = response.d;
                if (!result) {
                    $("#articlesTable tbody").html("");
                    $("#articlesPagination").html("");
                    return;
                }
                var articles = result.Data;
                var currentPage = result.CurrentPage;
                var totalPages = result.TotalPages;
                var html = "";
                $.each(articles, function (i, article) {
                    html += "<tr>" +
                        "<td><img src='" + (article.CoverImage || '../images/default.jpg') + "?t=" + Date.now() +
                        "' style='max-width:80px;height:60px' class='img-thumbnail'></td>" +
                        "<td>" + article.Title + "</td>" +
                        "<td>" + formatJsonDate(article.PublishDate) + "</td>" +
                        "<td>" +
                        "<button class='btn btn-sm btn-primary me-2' onclick='editArticle(" + article.Id + ")'>编辑</button>" +
                        "<button class='btn btn-sm btn-danger' onclick='deleteArticle(" + article.Id + ")'>删除</button>" +
                        "</td>" +
                        "</tr>";
                });
                $("#articlesTable tbody").html(html);
                var paginationHtml = buildPagination("loadArticles", currentPage, totalPages);
                $("#articlesPagination").html(paginationHtml);
            },
            error: function () {
                alert("加载文章失败");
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

    // 图片选择变化事件
    $('#editCoverImageFile').change(function (e) {
        var file = e.target.files[0];
        if (file) {
            var reader = new FileReader();
            reader.onload = function (e) {
                $('#coverImagePreview')
                    .attr('src', e.target.result)
                    .show();
            };
            reader.readAsDataURL(file);
        } else {
            $('#coverImagePreview').hide();
        }
    });

    // 编辑文章：通过 Ajax 获取文章数据并填充到模态框中
    function editArticle(id) {
        $.ajax({
            type: "POST",
            url: "AdminManage.aspx/GetArticleById",
            data: JSON.stringify({ id: id }),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            success: function (response) {
                var article = response.d;
                if (article) {
                    // 填充模态框数据
                    $("#editArticleId").val(article.Id);
                    $("#editTitle").val(article.Title);
                    $("#editContent").val(article.Content);
                    $("#editCoverImage").val(article.CoverImage);
                    // 显示编辑模态框
                    $("#editArticleModal").modal("show");
                    if (article.CoverImage) {
                        $('#coverImagePreview')
                            .attr('src', article.CoverImage)
                            .show();
                    }
                } else {
                    alert("获取文章失败");
                }
            },
            error: function () {
                alert("请求出错");
            }
        });
    }

    // 保存编辑：调用 UpdateArticle 更新文章数据
    // 文件上传处理
    function uploadImage(file, callback) {
        var formData = new FormData();
        formData.append('file', file);

        $.ajax({
            url: '/Master/FileUploadHandler.ashx', // 使用现有处理器路径
            type: 'POST',
            data: formData,
            contentType: false,
            processData: false,
            success: function (response) {
                try {
                    var result = typeof response === 'string' ? JSON.parse(response) : response;
                    if (result.status === "success") {
                        // 更新隐藏字段和预览图（添加时间戳防缓存）
                        var newUrl = result.filePath + '?t=' + Date.now();
                        $('#editCoverImage').val(result.filePath);
                        $('#coverImagePreview')
                            .attr('src', newUrl)
                            .show();
                        callback(result.filePath);
                    } else {
                        alert('上传失败：' + result.message);
                    }
                } catch (e) {
                    alert('响应解析错误：' + e.message);
                }
            },
            error: function (xhr) {
                alert('上传错误：' + xhr.statusText);
            }
        });
    }

    // 保存文章逻辑
    function saveArticle() {
        var id = $("#editArticleId").val();
        var title = $("#editTitle").val();
        var content = $("#editContent").val();
        var fileInput = document.getElementById('editCoverImageFile');
        var file = fileInput.files[0];

        // 如果有新文件上传
        if (file) {
            uploadImage(file, function (newPath) {
                callUpdateApi(id, title, content, newPath);
            });
        } else {
            // 使用原有图片路径
            callUpdateApi(id, title, content, $('#editCoverImage').val());
        }
    }

    // 统一调用更新接口
    function callUpdateApi(id, title, content, coverImage) {
        $.ajax({
            type: "POST",
            url: "AdminManage.aspx/UpdateArticle",
            data: JSON.stringify({
                id: parseInt(id),
                title: title,
                content: content,
                coverImage: coverImage
            }),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            success: function (response) {
                if (response.d) {
                    // 刷新列表并添加随机参数防止缓存
                    loadArticles(1);
                    // 关闭模态框并重置表单
                    $("#editArticleModal").modal("hide");
                    $('#coverImagePreview').hide().attr('src', '#');
                    $('#editCoverImageFile').val('');
                }
            }
        });
    }
    function updateArticle(id, title, content, coverImage) {
        $.ajax({
            type: "POST",
            url: "AdminManage.aspx/UpdateArticle",
            data: JSON.stringify({
                id: parseInt(id),
                title: title,
                content: content,
                coverImage: coverImage
            }),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            success: function (response) {
                if (response.d) {
                    alert("文章更新成功");
                    $("#editArticleModal").modal("hide");
                    loadArticles(1);
                    // 重置表单
                    $('#editCoverImageFile').val('');
                    $('#coverImagePreview').hide().attr('src', '#');
                } else {
                    alert("文章更新失败");
                }
            },
            error: function () {
                alert("请求出错");
            }
        });
    }

    // 删除文章
    function deleteArticle(id) {
        if (!confirm("确定删除此文章吗？（关联的附件和封面图片将永久删除）")) return;
        $.ajax({
            type: "POST",
            url: "AdminManage.aspx/DeleteArticle",
            data: JSON.stringify({ id: id }),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            success: function (response) {
                if (response.d) {
                    alert("文章删除成功");
                    loadArticles(1);
                } else {
                    alert("文章删除失败");
                }
            },
            error: function () {
                alert("请求出错");
            }
        });
    }
</script>

<!-- 编辑文章模态框 -->
<div class="modal fade" id="editArticleModal" tabindex="-1" role="dialog" aria-labelledby="editArticleModalLabel" aria-hidden="true">
    <div class="modal-dialog" role="document">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title" id="editArticleModalLabel">编辑文章</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="关闭"></button>
            </div>
            <div class="modal-body">
                <input type="hidden" id="editArticleId" />
                <div class="mb-3">
                    <label for="editTitle" class="form-label">标题</label>
                    <input type="text" class="form-control" id="editTitle" />
                </div>
                <div class="mb-3">
                    <label for="editContent" class="form-label">内容</label>
                    <textarea class="form-control" id="editContent" rows="5"></textarea>
                </div>
                <div class="mb-3">
                    <label for="editCoverImageFile" class="form-label">封面图片</label>
                    <input type="file" class="form-control" id="editCoverImageFile" accept="image/*" />
                    <div class="mt-2">
                        <img id="coverImagePreview" src="#" alt="封面预览" style="max-width: 200px; display: none;" class="img-thumbnail" />
                    </div>
                    <input type="hidden" id="editCoverImage" />
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">取消</button>
                <button type="button" class="btn btn-primary" onclick="saveArticle()">保存</button>
            </div>
        </div>
    </div>
</div>
