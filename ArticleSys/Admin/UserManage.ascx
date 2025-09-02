<%@ Control Language="C#" AutoEventWireup="true" CodeBehind="UserManage.ascx.cs" Inherits="ArticleSys.Admin.UserManage" %>
<div class="module">
    <h3 class="mb-4">用户管理</h3>
    <table id="usersTable" class="table table-hover">
        <thead class="table-light">
            <tr>
                <th>用户名</th>
                <th>邮箱</th>
                <th>手机号</th>
                <th style="width:150px">操作</th>
            </tr>
        </thead>
        <tbody></tbody>
    </table>
    <div id="usersPagination"></div>
</div>

<!-- 修改用户信息弹出层 (Bootstrap Modal) -->
<div id="editUserModal" class="modal fade" tabindex="-1" role="dialog" aria-labelledby="editUserModalLabel" aria-hidden="true">
    <div class="modal-dialog" role="document">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title" id="editUserModalLabel">修改用户信息</h5>
                <button type="button" class="close" data-dismiss="modal" aria-label="Close" onclick="closeEditModal()">
                    <span aria-hidden="true">&times;</span>
                </button>
            </div>
            <div class="modal-body">
                <form id="editUserForm">
                    <div class="form-group">
                        <label for="editUsername">用户名</label>
                        <input type="text" class="form-control" id="editUsername" readonly />
                    </div>
                    <div class="form-group">
                        <label for="editEmail">邮箱</label>
                        <input type="email" class="form-control" id="editEmail" />
                    </div>
                    <div class="form-group">
                        <label for="editPhoneNumber">手机号</label>
                        <input type="text" class="form-control" id="editPhoneNumber" />
                    </div>
                    <button type="button" class="btn btn-primary" onclick="updateUser()">保存</button>
                </form>
            </div>
        </div>
    </div>
</div>

<script type="text/javascript">
    $(document).ready(function () {
        loadUsers(1);
    });

    // 加载用户列表
    function loadUsers(pageIndex) {
        $.ajax({
            type: "POST",
            url: "AdminManage.aspx/GetUsersPaged",
            data: JSON.stringify({ pageIndex: pageIndex }),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            success: function (response) {
                var result = response.d;
                if (!result) {
                    $("#usersTable tbody").html("");
                    $("#usersPagination").html("");
                    return;
                }
                var users = result.Data;
                var currentPage = result.CurrentPage;
                var totalPages = result.TotalPages;
                var html = "";
                $.each(users, function (i, user) {
                    html += "<tr>" +
                        "<td>" + user.Username + "</td>" +
                        "<td>" + (user.Email || "") + "</td>" +
                        "<td>" + (user.PhoneNumber || "") + "</td>" +
                        "<td>" +
                        (user.Username.toLowerCase() != "admin" ?
                            "<button class='btn btn-sm btn-danger' onclick='deleteUser(" + user.Id + ")'>删除</button>" +
                            "<button class='btn btn-sm btn-info ml-2' onclick='editUser(" + user.Id + ")'>修改</button>" : "") +
                        "</td>" +
                        "</tr>";
                });
                $("#usersTable tbody").html(html);
                var paginationHtml = buildPagination("loadUsers", currentPage, totalPages);
                $("#usersPagination").html(paginationHtml);
            },
            error: function () {
                alert("加载用户失败");
            }
        });
    }

    // 编辑用户信息
    function editUser(userId) {
        $.ajax({
            type: "POST",
            url: "AdminManage.aspx/GetUserById",
            data: JSON.stringify({ id: userId }),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            success: function (response) {
                var user = response.d;
                if (user) {
                    // 填充表单
                    $("#editUsername").val(user.Username);
                    $("#editEmail").val(user.Email);
                    $("#editPhoneNumber").val(user.PhoneNumber);
                    $("#editUserModal").modal('show');  // 使用 Bootstrap 模态框显示
                }
            },
            error: function () {
                alert("获取用户信息失败");
            }
        });
    }

    // 更新用户信息
    function updateUser() {
        var userId = $("#editUsername").val();  // 用户名即为ID
        var email = $("#editEmail").val();
        var phoneNumber = $("#editPhoneNumber").val();

        $.ajax({
            type: "POST",
            url: "AdminManage.aspx/UpdateUser",
            data: JSON.stringify({ id: userId, email: email, phoneNumber: phoneNumber }),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            success: function (response) {
                if (response.d) {
                    alert("用户信息更新成功");
                    closeEditModal();
                    loadUsers(1);  // 重新加载用户列表
                } else {
                    alert("用户信息更新失败");
                }
            },
            error: function () {
                alert("请求失败");
            }
        });
    }

    // 关闭编辑用户信息弹出层
    function closeEditModal() {
        $("#editUserModal").modal('hide');
    }

    // 分页功能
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

    // 删除用户
    function deleteUser(id) {
        if (!confirm("确定删除此用户吗？")) return;
        $.ajax({
            type: "POST",
            url: "AdminManage.aspx/DeleteUser",
            data: JSON.stringify({ id: id }),
            contentType: "application/json; charset=utf-8",
            dataType: "json",
            success: function (response) {
                if (response.d) {
                    alert("用户删除成功");
                    loadUsers(1);
                } else {
                    alert("用户删除失败");
                }
            },
            error: function () {
                alert("请求出错");
            }
        });
    }
</script>
