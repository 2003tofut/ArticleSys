<%@ Page Language="C#" AutoEventWireup="true" CodeBehind="AdminManage.aspx.cs" Inherits="ArticleSys.Admin.AdminManage" %>
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8" />
    <title>后台管理</title>
    <!-- Bootstrap 5 CSS -->
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet" />
    <style>
        .nav-pills .nav-link {
            margin: 2px 0;
            border: 1px solid #dee2e6;
            transition: all 0.3s ease;
        }
        .nav-pills .nav-link.active {
            border-color: #0d6efd;
            box-shadow: 0 0 0 2px rgba(13, 110, 253, 0.25);
        }
        .module-container {
            margin-top: 20px;
        }
        /* 分页样式 */
        .pagination {
            display: inline-block;
            margin: 10px 0;
        }
        .pagination .page-link,
        .pagination .current-page {
            display: inline-block;
            margin: 0 2px;
            padding: 6px 12px;
            border: 1px solid #ddd;
            text-decoration: none;
            color: #007bff;
            border-radius: 4px;
        }
        .pagination .page-link:hover {
            background-color: #e9ecef;
        }
        .pagination .current-page {
            background-color: #007bff;
            border-color: #007bff;
            color: #fff;
        }
    </style>
    <!-- jQuery 与 Bootstrap JS -->
    <script src="https://code.jquery.com/jquery-3.6.0.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        $(document).ready(function () {
            // 导航切换，显示对应模块的容器（.module-container）
            $(".module-link").click(function (e) {
                e.preventDefault();
                $(".module-link").removeClass("active");
                $(this).addClass("active");
                var target = $(this).data("target");
                $(".module-container").hide();
                $("#" + target).show();
            });
            // 默认显示文章管理模块
            $(".module-link[data-target='articleModule']").click();
        });

        // 退出登录（调用后台 WebMethod）
        function logout() {
            $.ajax({
                type: "POST",
                url: "AdminManage.aspx/Logout",
                data: '{}',
                contentType: "application/json; charset=utf-8",
                dataType: "json",
                success: function (response) {
                    if (response.d) {
                        window.location.href = "../Login.aspx";
                    } else {
                        alert("退出失败");
                    }
                },
                error: function () {
                    alert("退出请求出错");
                }
            });
        }
    </script>
</head>
<body>
    <div class="container mt-4">
        <div class="d-flex justify-content-between align-items-center mb-4">
            <h2>后台管理</h2>
            <button id="logoutBtn" class="btn btn-danger" onclick="logout()">退出管理员</button>
        </div>
        <div class="row">
            <!-- 左侧导航 -->
            <div class="col-md-3">
                <ul class="nav flex-column nav-pills">
                    <li class="nav-item">
                        <a href="#" class="nav-link module-link" data-target="articleModule">文章管理</a>
                    </li>
                    <li class="nav-item">
                        <a href="#" class="nav-link module-link" data-target="commentModule">评论管理</a>
                    </li>
                    <li class="nav-item">
                        <a href="#" class="nav-link module-link" data-target="userModule">用户管理</a>
                    </li>
                </ul>
            </div>
            <!-- 右侧模块容器 -->
            <div class="col-md-9">
                <!-- 文章管理模块 -->
                <div id="articleModule" class="module-container">
                    <%@ Register Src="ArticleManage.ascx" TagPrefix="uc" TagName="ArticleManage" %>
                    <uc:ArticleManage ID="ArticleManageControl" runat="server" />
                </div>
                <!-- 评论管理模块 -->
                <div id="commentModule" class="module-container" style="display:none;">
                    <%@ Register Src="CommentManage.ascx" TagPrefix="uc" TagName="CommentManage" %>
                    <uc:CommentManage ID="CommentManageControl" runat="server" />
                </div>
                <!-- 用户管理模块 -->
                <div id="userModule" class="module-container" style="display:none;">
                    <%@ Register Src="UserManage.ascx" TagPrefix="uc" TagName="UserManage" %>
                    <uc:UserManage ID="UserManageControl" runat="server" />
                </div>
            </div>
        </div>
    </div>
</body>
</html>
