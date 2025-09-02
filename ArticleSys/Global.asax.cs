// Global.asax.cs (登录项目 ArticleSys on :44372)
using System;
using System.Web;

namespace ArticleSys
{
    public class Global : HttpApplication
    {
        protected void Application_BeginRequest(object sender, EventArgs e)
        {
            var req = HttpContext.Current.Request;
            var res = HttpContext.Current.Response;

            // 允许来自后台管理系统的跨域调用
            res.AddHeader("Access-Control-Allow-Origin", "https://localhost:44340");
            res.AddHeader("Access-Control-Allow-Credentials", "true");
            res.AddHeader("Access-Control-Allow-Headers", "Content-Type");
            res.AddHeader("Access-Control-Allow-Methods", "GET, POST, OPTIONS");

            if (req.HttpMethod == "OPTIONS")
            {
                res.StatusCode = 200;
                res.End();
            }
        }
    }
}
