<%@ Page Language="C#" AutoEventWireup="true" CodeBehind="EditArticle.aspx.cs" Inherits="ArticleSys.EditArticle" ValidateRequest="false"%>

<!DOCTYPE html>
<html>
<head>
    <title>修改文章</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet" />
    <script src="../tinymce/js/tinymce/tinymce.min.js"></script>
    <script src="https://code.jquery.com/jquery-3.6.0.min.js"></script>
    <script>
        $(document).ready(function () {
            loadCategories();
            const articleId = new URLSearchParams(window.location.search).get("ArticleId");
            if (articleId) {
                loadArticleData(articleId);
            }
        });

        // 加载文章数据（包含封面图片路径）
        function loadArticleData(articleId) {
            $.ajax({
                type: "POST",
                url: "EditArticle.aspx/GetArticleData",
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                data: JSON.stringify({ articleId: articleId }),
                success: function (response) {
                    if (response && response.d) {
                        $("#txtTitle").val(response.d.title);
                        $("#ddlCategory").val(response.d.categoryId);
                        // 初始化 TinyMCE 编辑器，并设置内容
                        tinymce.init({
                            selector: '#txtContent',
                            plugins: 'lists link image table code',
                            toolbar: 'undo redo | bold italic underline | alignleft aligncenter alignright alignjustify | bullist numlist | link image | table | code',
                            height: 300,
                            setup: function (editor) {
                                editor.on('init', function () {
                                    editor.setContent(response.d.content);
                                });
                            }
                        });
                        // 如果文章已有封面，则显示预览，并保存到隐藏域
                        if (response.d.coverImage && response.d.coverImage !== "") {
                            $("#coverPreview").attr("src", response.d.coverImage).show();
                            $("#hiddenCoverImage").val(response.d.coverImage);
                        }
                    } else {
                        alert("未找到文章数据！");
                    }
                },
                error: function () {
                    console.error("加载文章数据失败！");
                }
            });
        }

        // 加载分类数据
        function loadCategories() {
            $.ajax({
                type: "POST",
                url: "EditArticle.aspx/GetCategories",
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    if (response && response.d) {
                        const categorySelect = $("#ddlCategory");
                        categorySelect.empty();
                        response.d.forEach(function (category) {
                            categorySelect.append(
                                `<option value="${category.id}">${category.name}</option>`
                            );
                        });
                    }
                },
                error: function () {
                    console.error("加载类别数据失败！");
                }
            });
        }

        // 更新文章：先上传封面（如果选择了新文件），再提交文章更新
        function updateArticle() {
            const fileInput = document.getElementById("fileCoverImage");
            if (fileInput.files && fileInput.files.length > 0) {
                // 如果选择了新封面，则先上传文件
                uploadCoverImage(fileInput.files[0], function (coverImagePath) {
                    sendUpdate(coverImagePath);
                });
            } else {
                // 没有选择新封面，则使用已有封面路径（隐藏域中保存）
                var existingCoverImage = $("#hiddenCoverImage").val();
                sendUpdate(existingCoverImage);
            }
        }

        // 调用 FileUploadHandler 上传封面文件
        function uploadCoverImage(file, callback) {
            var formData = new FormData();
            formData.append("file", file);
            $.ajax({
                url: "../Master/FileUploadHandler.ashx",
                type: "POST",
                data: formData,
                contentType: false,
                processData: false,
                success: function (response) {
                    // 返回可能是字符串或对象，此处统一解析
                    var result = (typeof response === "object") ? response : JSON.parse(response);
                    if (result.status === "success") {
                        callback(result.filePath);
                    } else {
                        alert("封面上传失败：" + result.message);
                    }
                },
                error: function () {
                    alert("封面上传出错！");
                }
            });
        }

        // 提交文章更新请求，传递封面图片路径
        function sendUpdate(coverImagePath) {
            const articleId = new URLSearchParams(window.location.search).get("ArticleId");
            const title = $("#txtTitle").val();
            const content = tinymce.get("txtContent").getContent();
            const categoryId = $("#ddlCategory").val();

            $.ajax({
                type: "POST",
                url: "EditArticle.aspx/UpdateArticle",
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                data: JSON.stringify({ articleId: articleId, title: title, content: content, categoryId: categoryId, coverImagePath: coverImagePath }),
                success: function (response) {
                    if (response.d && response.d.success) {
                        alert("文章更新成功！");
                        window.location.href = response.d.redirectUrl;
                    } else {
                        alert("更新失败：" + response.d.errorMessage);
                    }
                },
                error: function () {
                    console.error("更新文章失败！");
                }
            });
        }
    </script>
</head>
<body>
    <div class="container mt-4">
        <h2>修改文章</h2>
        <div class="mb-3">
            <label for="txtTitle" class="form-label">标题</label>
            <input type="text" id="txtTitle" class="form-control" placeholder="请输入文章标题" />
        </div>
        <div class="mb-3">
            <label for="txtContent" class="form-label">内容</label>
            <textarea id="txtContent" class="form-control"></textarea>
        </div>
        <div class="mb-3">
            <label for="ddlCategory" class="form-label">文章类别</label>
            <select id="ddlCategory" class="form-select"></select>
        </div>
        <!-- 封面图片上传及预览 -->
        <div class="mb-3">
            <label for="fileCoverImage" class="form-label">封面图片</label>
            <input type="file" id="fileCoverImage" class="form-control" accept="image/*" />
            <img id="coverPreview" src="" class="mt-2" style="max-width:200px; display:none;" />
            <!-- 隐藏域保存原有封面路径 -->
            <input type="hidden" id="hiddenCoverImage" value="" />
        </div>
        <button type="button" class="btn btn-primary" onclick="updateArticle()">更新文章</button>
    </div>
</body>
</html>
