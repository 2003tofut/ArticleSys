using System;
using System.Linq;
using System.Web.UI.WebControls;
using ArticleSys.Model;

namespace ArticleSys.Master
{
    public partial class Site : System.Web.UI.MasterPage
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!IsPostBack)
            {
                LoadCategories();
            }
        }

        /// <summary>
        /// 从数据库加载分类并绑定到下拉菜单
        /// </summary>
        private void LoadCategories()
        {
            using (var context = new ArticleDBEntities())
            {
                var categories = context.Categories
                    .Select(c => new { c.Id, c.CategoryName })
                    .ToList();

                ddlCategories.DataSource = categories;
                ddlCategories.DataTextField = "CategoryName"; // 显示的文本
                ddlCategories.DataValueField = "Id";          // 选项的值
                ddlCategories.DataBind();

                // 添加默认选项（已在标记中定义，此处确保其存在）
                if (ddlCategories.Items.FindByValue("0") == null)
                {
                    ddlCategories.Items.Insert(0, new ListItem("请选择分类", "0"));
                }
            }
        }

        /// <summary>
        /// 处理下拉菜单选择更改事件，重定向到 CategoryArticles.aspx
        /// </summary>
        protected void ddlCategories_SelectedIndexChanged(object sender, EventArgs e)
        {
            string selectedCategoryId = ddlCategories.SelectedValue;
            if (selectedCategoryId != "0") // 排除默认选项
            {
                Response.Redirect($"CategoryArticles.aspx?categoryId={selectedCategoryId}");
            }
        }
    }
}