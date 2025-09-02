using System;

namespace ArticleSys
{
    public partial class CacheViewer : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // 不需要在服务器端做任何缓存数据绑定，全部由前端 JS 动态获取并渲染
        }
    }
}
