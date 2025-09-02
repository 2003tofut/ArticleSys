<%@ Page Title="" Language="C#" MasterPageFile="~/Master/Site.Master" AutoEventWireup="true" CodeBehind="PublishArticle.aspx.cs" Inherits="ArticleSys.Master.PublishArticle" %>

<asp:Content ID="Content1" ContentPlaceHolderID="MainContent" runat="server">
    <link rel="stylesheet" href="../Css/PublishArticle.css" />
    <style>
        /* 为AI按钮增加一点间距 */
        .ai-button {
            margin-left: 10px;
            font-size: 0.8em;
            padding: 4px 8px;
        }
        .form-group label {
            display: flex;
            align-items: center;
        }
    </style>
    <div class="container">
        <h2 id="lblUsername">欢迎, <%= Session["Username"] ?? "游客" %>!</h2>
        <h3>发布文章</h3>
        <div id="lblError" class="error-message"></div>
        <div class="form-group">
            <label for="txtTitle">标题</label>
            <input type="text" id="txtTitle" class="form-control" placeholder="请输入文章标题" />
        </div>
        <div class="form-group">
            <%-- ===== 修改点 1: 在label中增加AI生成内容的按钮 ===== --%>
            <label for="txtContent">
                内容
                <button type="button" id="btnGenerateContent" class="btn btn-info ai-button">🚀 一键生成内容</button>
            </label>
            <textarea id="txtContent" name="txtContent"></textarea>
        </div>
        <div class="form-group">
            <label for="ddlCategory">文章类别</label>
            <select id="ddlCategory" class="form-select"></select>
        </div>
        <div class="form-group">
            <label for="fileAttachment">上传附件</label>
            <input type="file" id="fileAttachment" class="form-control" />
            <div id="uploadProgressContainer" style="display:none; margin-top:10px;">
                <progress id="uploadProgress" value="0" max="100" style="width:100%;"></progress>
                <span id="uploadPercentage">0%</span>
            </div>
            <p class="text-muted">支持格式：pdf, doc, docx, jpg, png，最大2MB</p>
        </div>
        <div class="form-group">
            <%-- ===== 修改点 2: 在label中增加AI生成封面的按钮 ===== --%>
            <label for="fileCoverImage">
                上传封面图片
                <button type="button" id="btnGenerateCover" class="btn btn-success ai-button">🎨 一键生成封面</button>
            </label>
            <input type="file" id="fileCoverImage" class="form-control" />
            <p class="text-muted">支持格式：jpg, png，最大2MB</p>
            <%-- ===== 修改点 3: 增加AI封面预览区域 ===== --%>
            <div id="coverPreviewContainer" style="display:none; margin-top:10px;">
                <p>AI 生成的封面预览:</p>
                <img id="coverPreviewImage" src="" alt="封面预览" style="max-width:200px; border:1px solid #ccc; border-radius: 4px;" />
            </div>
        </div>
        <button type="button" class="btn btn-primary" onclick="publishArticle();">发布文章</button>
    </div>

    <script src="../tinymce/js/tinymce/tinymce.min.js"></script>
    <script>
        // 用于保存文件上传后返回的路径
        var uploadedAttachmentPath = "";
        // ===== 修改点 4: 新增变量保存封面图片路径(来自AI或上传) =====
        var coverImagePath = "";

        tinymce.init({
            selector: '#txtContent',
            height: 400,
            plugins: 'advlist autolink lists link image charmap preview anchor searchreplace visualblocks code fullscreen insertdatetime media table help wordcount',
            toolbar: 'undo redo | bold italic underline | alignleft aligncenter alignright alignjustify | bullist numlist outdent indent | link image | code preview',
            menubar: false,
            branding: false
        });

        // 加载文章类别 (此函数无需修改)
        function loadCategories() {
            $.ajax({
                type: "POST",
                url: "PublishArticle.aspx/GetCategories",
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    if (response && response.d) {
                        const options = response.d.map(category =>
                            `<option value="${category.Id}">${category.CategoryName}</option>`
                        ).join('');
                        $('#ddlCategory').html(options);
                    }
                },
                error: function () {
                    $('#lblError').text("加载类别失败，请稍后重试。").css("color", "red");
                }
            });
        }

        $(document).ready(function () {
            loadCategories();

            // 附件上传逻辑 (此部分无需修改)
            $('#fileAttachment').change(function () {
                var file = this.files[0];
                if (file) {
                    $("#uploadProgressContainer").show();
                    $("#uploadProgress").val(0);
                    $("#uploadPercentage").text("0%");
                    uploadFile(file, function (filePath) {
                        uploadedAttachmentPath = filePath;
                    });
                }
            });

            // ===== 修改点 5: 绑定AI生成按钮的点击事件 =====
            // “一键生成内容”按钮事件
            $('#btnGenerateContent').on('click', function () {
                const title = $('#txtTitle').val().trim();
                if (!title) {
                    $('#lblError').text("请先输入文章标题，AI需要根据标题生成内容。").css("color", "red");
                    return;
                }

                const btn = $(this);
                const originalText = btn.html();
                btn.prop('disabled', true).html('🧠 正在生成...');

                $.ajax({
                    type: "POST",
                    url: "/ChatHandler.ashx", // 调用通用的ChatHandler
                    contentType: "application/json; charset=utf-8",
                    dataType: "json",
                    data: JSON.stringify({
                        prompt: `请根据以下标题，生成一篇格式良好、内容详细的文章： "${title}"`,
                        isImage: false
                    }),
                    success: function (res) {
                        if (res.error) {
                            $('#lblError').text(`内容生成失败: ${res.error}`).css("color", "red");
                        } else {
                            // 将返回的Markdown或文本设置为TinyMCE的内容
                            tinymce.get('txtContent').setContent(res.d.replace(/\n/g, '<br/>'));
                            $('#lblError').text("内容已生成！").css("color", "green");
                        }
                    },
                    error: function () {
                        $('#lblError').text("调用AI内容生成接口失败。").css("color", "red");
                    },
                    complete: function () {
                        btn.prop('disabled', false).html(originalText);
                    }
                });
            });

            // “一键生成封面”按钮事件
            $('#btnGenerateCover').on('click', function () {
                const title = $('#txtTitle').val().trim();
                if (!title) {
                    $('#lblError').text("请先输入文章标题，AI需要根据标题生成封面。").css("color", "red");
                    return;
                }

                const btn = $(this);
                const originalText = btn.html();
                btn.prop('disabled', true).html('🎨 正在生成...');

                $.ajax({
                    type: "POST",
                    url: "/ChatHandler.ashx", // 同样调用ChatHandler
                    contentType: "application/json; charset=utf-8",
                    dataType: "json",
                    data: JSON.stringify({
                        prompt: `为文章标题“${title}”生成一张精美的封面图，风格可以是赛博朋克、水墨画、或概念艺术`,
                        isImage: true
                    }),
                    success: function (res) {
                        if (res.error) {
                            $('#lblError').text(`封面生成失败: ${res.error}`).css("color", "red");
                        } else {
                            coverImagePath = res.imageUrl; // 保存AI生成的图片URL
                            $('#coverPreviewImage').attr('src', coverImagePath);
                            $('#coverPreviewContainer').show();
                            $('#fileCoverImage').prop('disabled', true); // 禁用手动上传
                            $('#lblError').text("封面已生成！").css("color", "green");
                        }
                    },
                    error: function () {
                        $('#lblError').text("调用AI封面生成接口失败。").css("color", "red");
                    },
                    complete: function () {
                        btn.prop('disabled', false).html(originalText);
                    }
                });
            });
        });

        // ===== 修改点 6: 修改 publishArticle 函数以适应AI生成封面逻辑 =====
        function publishArticle() {
            var title = $('#txtTitle').val();
            var content = tinymce.get('txtContent').getContent();
            var categoryId = $('#ddlCategory').val();

            if (!title || !content || !categoryId) {
                $('#lblError').text("标题、内容和类别不能为空。").css("color", "red");
                return;
            }

            if ($('#fileAttachment')[0].files.length > 0 && !uploadedAttachmentPath) {
                $('#lblError').text("附件正在上传，请稍等...").css("color", "red");
                return;
            }

            // 如果 coverImagePath 已经有值（来自 AI 生成），则直接发布
            if (coverImagePath) {
                publishArticleWithFile(title, content, categoryId, uploadedAttachmentPath, coverImagePath);
            } else {
                // 否则，走手动上传封面流程
                var coverImageFile = $('#fileCoverImage')[0].files[0];
                uploadCoverImage(coverImageFile, function (manualCoverPath) {
                    publishArticleWithFile(title, content, categoryId, uploadedAttachmentPath, manualCoverPath);
                });
            }
        }

        function publishArticleWithFile(title, content, categoryId, filePath, finalCoverImagePath) {
            $.ajax({
                type: "POST",
                url: "PublishArticle.aspx/PublishArticleMethod",
                data: JSON.stringify({
                    title: title,
                    content: content,
                    categoryId: categoryId,
                    attachment: filePath,
                    coverImage: finalCoverImagePath // 传递 AI 生成的 URL 或手动上传的路径
                }),
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    var result = response.d;
                    if (result.status === "success") {
                        $('#lblError').text(result.message).css("color", "green");
                        setTimeout(function () {
                            if (result.redirectUrl) {
                                window.location.href = result.redirectUrl;
                            }
                        }, 2000);
                    } else {
                        $('#lblError').text(result.message).css("color", "red");
                    }
                },
                error: function () {
                    $('#lblError').text("发布文章时出现错误，请稍后再试。").css("color", "red");
                }
            });
        }

        // 附件上传处理 (此函数无需修改)
        function uploadFile(file, callback) {
            var formData = new FormData();
            formData.append("file", file);
            $.ajax({
                url: "FileUploadHandler.ashx", type: "POST", data: formData,
                processData: false, contentType: false, dataType: "json",
                xhr: function () {
                    var xhr = new window.XMLHttpRequest();
                    xhr.upload.addEventListener("progress", function (evt) {
                        if (evt.lengthComputable) {
                            var percentComplete = Math.round((evt.loaded / evt.total) * 100);
                            $("#uploadProgress").val(percentComplete);
                            $("#uploadPercentage").text(percentComplete + "%");
                        }
                    }, false);
                    return xhr;
                },
                success: function (response) {
                    $("#uploadProgress").val(100);
                    $("#uploadPercentage").text("100%");
                    setTimeout(() => { $("#uploadProgressContainer").hide(); }, 1000);
                    if (response.status === "success") {
                        callback(response.filePath);
                    } else {
                        $('#lblError').text(response.message).css("color", "red");
                    }
                },
                error: function () {
                    $("#uploadProgressContainer").hide();
                    $('#lblError').text("附件上传失败，请稍后再试。").css("color", "red");
                }
            });
        }

        // 封面图片上传处理 (此函数无需修改)
        function uploadCoverImage(file, callback) {
            if (!file) {
                callback("");
                return;
            }
            var formData = new FormData();
            formData.append("file", file);
            $.ajax({
                url: "FileUploadHandler.ashx", type: "POST", data: formData,
                processData: false, contentType: false, dataType: "json",
                success: function (response) {
                    if (response.status === "success") {
                        callback(response.filePath);
                    } else {
                        $('#lblError').text(response.message).css("color", "red");
                    }
                },
                error: function () {
                    $('#lblError').text("封面上传失败，请稍后再试。").css("color", "red");
                }
            });
        }

        
    </script>
</asp:Content>