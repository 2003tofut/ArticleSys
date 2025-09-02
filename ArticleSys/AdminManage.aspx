<%@ Page Language="C#" AutoEventWireup="true" CodeBehind="AdminManage.aspx.cs" Inherits="ArticleSys.AdminManage" %>
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8" />
    <title>后台管理</title>
    <!-- 引入 Bootstrap CSS 或其他样式 -->
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet" />
</head>
<body>
    <div class="container mt-4">
        <div class="d-flex justify-content-between align-items-center mb-4">
            <h2>后台管理</h2>
            <button id="logoutBtn" class="btn btn-danger">退出管理员</button>
        </div>

        <!-- 功能菜单（文章管理 / 评论管理 / 用户管理） -->
        <ul class="nav nav-pills mb-3">
            <li class="nav-item">
                <a class="nav-link active" href="#" onclick="loadModule('AdminArticles.aspx')">文章管理</a>
            </li>
            <li class="nav-item">
                <a class="nav-link" href="#" onclick="loadModule('AdminComments.aspx')">评论管理</a>
            </li>
            <li class="nav-item">
                <a class="nav-link" href="#" onclick="loadModule('AdminUsers.aspx')">用户管理</a>
            </li>
        </ul>

        <!-- 用于异步加载子页面的容器 -->
        <div id="moduleContainer"></div>
    </div>

    <!-- jQuery / Bootstrap JS -->
    <script src="https://code.jquery.com/jquery-3.6.0.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        $(document).ready(function () {
            // 默认加载“文章管理”模块
            loadModule('AdminArticles.aspx');

            // 退出管理员
            $("#logoutBtn").click(function () {
                $.ajax({
                    type: "POST",
                    url: "AdminManage.aspx/Logout",
                    data: '{}',
                    contentType: "application/json; charset=utf-8",
                    dataType: "json",
                    success: function (response) {
                        if (response.d) {
                            window.location.href = "Login.aspx";
                        } else {
                            alert("退出失败");
                        }
                    },
                    error: function () {
                        alert("退出请求出错");
                    }
                });
            });
        });

        // 用 jQuery.load() 动态加载指定页面到 #moduleContainer
        function loadModule(pageUrl) {
            $("#moduleContainer").load(pageUrl);
        }
    </script>
</body>
</html>
