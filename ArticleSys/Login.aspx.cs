using System;
using System.Linq;
using System.Web;
using System.Web.Services;
using System.Security.Cryptography;
using System.Text;
using ArticleSys;
using ArticleSys.Model;

namespace ArticleSys
{
    public partial class Login : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (Session["Username"] != null)
            {
                // 根据用户类型跳转
                if (Session["IsAdmin"] != null && (bool)Session["IsAdmin"])
                {
                    Response.Redirect("~/Admin/AdminManage.aspx");
                }
                else
                {
                    Response.Redirect("~/Master/Default.aspx");
                }
            }

            // 自动登录处理
            if (Request.Cookies["AutoLogin"] != null)
            {
                var cookie = Request.Cookies["AutoLogin"];
                string username = cookie["Username"];
                string password = cookie["Password"];

                if (ValidateLoginAuto(username, password))
                {
                    if (Session["IsAdmin"] != null && (bool)Session["IsAdmin"])
                    {
                        Response.Redirect("~/Admin/AdminManage.aspx");
                    }
                    else
                    {
                        Response.Redirect("~/Master/Default.aspx");
                    }
                }
            }
        }

        [WebMethod]
        public static string ValidateLogin(string username, string password, bool rememberMe, string userType)
        {
            using (var context = new ArticleDBEntities())
            {
                var user = context.Users.FirstOrDefault(u => u.Username == username);

                if (user != null)
                {
                    string encryptedPassword = EncryptPassword(password);

                    if (user.Password == encryptedPassword || user.Password == password)
                    {
                        // 如果旧密码是明文，更新为加密密码
                        if (user.Password == password)
                        {
                            user.Password = encryptedPassword;
                            context.SaveChanges();
                        }

                        // 根据前端选择进行身份校验
                        bool isAdmin = user.IsAdmin.GetValueOrDefault();
                        // 如果前端选择为管理员，但数据库中非管理员，或者反之，则返回失败
                        if ((userType == "admin" && !isAdmin) || (userType == "user" && isAdmin))
                        {
                            return "fail";
                        }

                        SetUserSession(user, rememberMe, encryptedPassword);
                        return isAdmin ? "admin" : "user";
                    }
                }
                return "fail";
            }
        }

        // 设置 Session 与 Cookie
        private static void SetUserSession(Users user, bool rememberMe, string encryptedPassword)
        {
            HttpContext.Current.Session["UserId"] = user.Id;
            HttpContext.Current.Session["Username"] = user.Username;
            HttpContext.Current.Session["IsAdmin"] = user.IsAdmin;

            if (rememberMe)
            {
                HttpCookie autoLoginCookie = new HttpCookie("AutoLogin");
                autoLoginCookie["Username"] = user.Username;
                autoLoginCookie["Password"] = encryptedPassword;
                autoLoginCookie.Expires = DateTime.Now.AddDays(7);
                HttpContext.Current.Response.Cookies.Add(autoLoginCookie);
            }
        }

        // 自动登录验证方法
        public static bool ValidateLoginAuto(string username, string password)
        {
            using (var context = new ArticleDBEntities())
            {
                var user = context.Users.FirstOrDefault(u => u.Username == username);
                if (user != null && user.Password == password)
                {
                    HttpContext.Current.Session["UserId"] = user.Id;
                    HttpContext.Current.Session["Username"] = user.Username;
                    HttpContext.Current.Session["IsAdmin"] = user.IsAdmin;
                    return true;
                }
                return false;
            }
        }

        [WebMethod]
        public static string RegisterUser(string username, string password, string email, string phone)
        {
            using (var context = new ArticleDBEntities())
            {
                // 检查用户名是否存在
                if (context.Users.Any(u => u.Username == username))
                {
                    return "userExists";
                }

                // 检查邮箱是否存在
                if (context.Users.Any(u => u.Email == email))
                {
                    return "emailExists";
                }

                // 检查电话号码是否存在
                if (context.Users.Any(u => u.PhoneNumber == phone))
                {
                    return "phoneExists";
                }

                // 使用 MD5 加密密码
                string encryptedPassword = EncryptPassword(password);

                // 创建新用户（默认普通用户）
                var newUser = new Users()
                {
                    Username = username,
                    Password = encryptedPassword,
                    Email = email,
                    PhoneNumber = phone,
                    IsAdmin = false
                };

                context.Users.Add(newUser);
                int rowsAffected = context.SaveChanges();
                return rowsAffected > 0 ? "success" : "fail";
            }
        }

        // MD5 加密方法
        private static string EncryptPassword(string password)
        {
            using (MD5 md5 = MD5.Create())
            {
                byte[] inputBytes = Encoding.UTF8.GetBytes(password);
                byte[] hashBytes = md5.ComputeHash(inputBytes);
                StringBuilder sb = new StringBuilder();
                for (int i = 0; i < hashBytes.Length; i++)
                {
                    sb.Append(hashBytes[i].ToString("X2")); // 十六进制大写
                }
                return sb.ToString();
            }
        }
    }
}
