<%@ Page Language="C#" AutoEventWireup="true" CodeBehind="Login.aspx.cs" Inherits="ArticleSys.Login" %>

<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>登录</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0-alpha1/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="CSS/Login.css" />
    <script src="https://ajax.googleapis.com/ajax/libs/jquery/3.5.1/jquery.min.js"></script>
</head>
<body>
    <div class="login-container">
        <h2 id="formTitle">登录</h2>
        <!-- 错误信息 -->
        <div id="errorMessage" class="error-message"></div>
        <!-- 登录表单 -->
        <form id="loginForm">
            <div class="form-group">
                <label for="txtUsername">用户名</label>
                <input type="text" id="txtUsername" class="form-control" placeholder="请输入用户名" required />
            </div>
            <div class="form-group">
                <label for="txtPassword">密码</label>
                <input type="password" id="txtPassword" class="form-control" placeholder="请输入密码" required />
            </div>
            <!-- 新增下拉框选择身份 -->
            <div class="form-group">
                <label for="userType">身份</label>
                <select id="userType" class="form-control">
                    <option value="user">用户</option>
                    <option value="admin">管理员</option>
                </select>
            </div>
            <div class="form-group">
                <input type="checkbox" id="rememberMe" /> <label for="rememberMe">记住我</label>
            </div>
            <button type="submit" class="btn btn-primary" id="btnLogin">登录</button>
        </form>

        <form id="registerForm" style="display:none;" enctype="multipart/form-data">
            <div class="form-group">
                <label for="txtRegUsername">用户名</label>
                <input type="text" id="txtRegUsername" class="form-control" placeholder="请输入用户名" required />
            </div>
            <div class="form-group">
                <label for="txtRegPassword">密码</label>
                <input type="password" id="txtRegPassword" class="form-control" placeholder="请输入密码" required />
            </div>
            <div class="form-group">
                <label for="txtConfirmPassword">确认密码</label>
                <input type="password" id="txtConfirmPassword" class="form-control" placeholder="确认密码" required />
            </div>
            <div class="form-group">
                <label for="txtEmail">邮箱</label>
                <input type="email" id="txtEmail" class="form-control" placeholder="请输入邮箱" required />
            </div>
            <div class="form-group">
                <label for="txtPhone">电话号码</label>
                <input type="text" id="txtPhone" class="form-control" placeholder="请输入电话号码" required />
            </div>
            <button type="submit" class="btn btn-primary" id="btnRegister">注册</button>
        </form>

        <!-- 切换到注册或登录 -->
        <div class="register-link">
            <a href="javascript:void(0);" id="switchToRegister">没有账号？立即注册</a>
            <a href="javascript:void(0);" id="switchToLogin" style="display:none;">已经有账号？立即登录</a>
        </div>
        <!-- 游客进入链接 -->
        <div class="register-link">
            <a href="javascript:void(0);" id="btnGuest">游客进入</a>
        </div>
        <div class="register-link">
            <a id="toAdmin" href="https://localhost:44340/Login.aspx">后台管理系统</a>
        </div>
    </div>

    <!-- 自定义的AJAX脚本 -->
    <script>
        $(document).ready(function () {
            // 登录表单提交
            $("#loginForm").submit(function (event) {
                event.preventDefault();  // 阻止表单提交

                var username = $("#txtUsername").val();
                var password = $("#txtPassword").val();
                var rememberMe = $("#rememberMe").prop("checked");
                var userType = $("#userType").val();  // 获取身份下拉框值

                // 清空错误信息
                $("#errorMessage").text('');

                // 发起登录请求
                $.ajax({
                    url: 'Login.aspx/ValidateLogin',
                    type: 'POST',
                    data: JSON.stringify({ username: username, password: password, rememberMe: rememberMe, userType: userType }),
                    contentType: 'application/json; charset=utf-8',
                    dataType: 'json',
                    success: function (response) {
                        if (response.d === "admin") {
                            // 管理员跳转到管理页面
                            setTimeout(function () {
                                window.location.href = '../Admin/AdminManage.aspx';
                            }, 500);
                        } else if (response.d === "user") {
                            // 普通用户跳转到首页
                            setTimeout(function () {
                                window.location.href = '/Master/Default.aspx';
                            }, 500);
                        } else {
                            $("#errorMessage").text("用户名或密码错误或身份选择不匹配");
                        }
                    },
                    error: function () {
                        $("#errorMessage").text("登录请求失败，请稍后重试");
                    }
                });
            });

            // 注册表单提交
            $("#registerForm").submit(function (event) {
                event.preventDefault();  // 阻止表单提交

                var username = $("#txtRegUsername").val();
                var password = $("#txtRegPassword").val();
                var confirmPassword = $("#txtConfirmPassword").val();
                var email = $("#txtEmail").val();
                var phone = $("#txtPhone").val();

                // 清空错误信息
                $("#errorMessage").text('');
                if (password !== confirmPassword) {
                    $("#errorMessage").text('密码和确认密码不一致');
                    return;
                }

                // 邮箱格式验证
                var emailPattern = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/;
                if (!emailPattern.test(email)) {
                    $("#errorMessage").text('请输入有效的邮箱地址');
                    return;
                }

                var jsonData = {
                    username: username,
                    password: password,
                    email: email,
                    phone: phone
                };

                $.ajax({
                    url: 'Login.aspx/RegisterUser', // 后端注册接口
                    type: 'POST',
                    contentType: 'application/json; charset=utf-8',
                    dataType: 'json',
                    data: JSON.stringify(jsonData),
                    success: function (response) {
                        if (response.d === "success") {
                            $("#errorMessage").text('注册成功，跳转到登录页面');
                            setTimeout(function () {
                                $("#switchToLogin").click(); // 切换到登录页面
                            }, 2000);
                        } else if (response.d === "emailExists") {
                            $("#errorMessage").text("邮箱已存在");
                        } else if (response.d === "phoneExists") {
                            $("#errorMessage").text("电话号码已存在");
                        } else if (response.d === "userExists") {
                            $("#errorMessage").text("用户名已存在");
                        } else {
                            $("#errorMessage").text("注册失败，请稍后重试");
                        }
                    },
                    error: function () {
                        $("#errorMessage").text("注册请求失败，请稍后重试");
                    }
                });
            });

            // 切换到注册页面
            $("#switchToRegister").click(function () {
                $("#formTitle").text('注册');
                $("#loginForm").hide();
                $("#registerForm").show();
                $("#switchToRegister").hide();
                $("#switchToLogin").show();
            });

            // 切换到登录页面
            $("#switchToLogin").click(function () {
                $("#formTitle").text('登录');
                $("#loginForm").show();
                $("#registerForm").hide();
                $("#switchToRegister").show();
                $("#switchToLogin").hide();
            });

            // 游客进入按钮
            $("#btnGuest").click(function () {
                window.location.href = '/Master/Default.aspx';
            });
        });
    </script>
</body>
</html>
