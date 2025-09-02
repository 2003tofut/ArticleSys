using System;
using System.Web;
using System.Web.Services;

namespace ArticleSys
{
    public partial class AdminManage : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // 如果不是管理员，跳到登录页
            if (Session["IsAdmin"] == null || !(bool)Session["IsAdmin"])
            {
                Response.Redirect("Login.aspx");
            }
        }

        [WebMethod(EnableSession = true)]
        public static bool Logout()
        {
            HttpContext.Current.Session.Clear();
            HttpContext.Current.Session.Abandon();
            // 清空所有 Cookie
            foreach (string cookie in HttpContext.Current.Request.Cookies.AllKeys)
            {
                HttpCookie c = new HttpCookie(cookie);
                c.Expires = DateTime.Now.AddDays(-1);
                HttpContext.Current.Response.Cookies.Add(c);
            }
            return true;
        }
    }
}
