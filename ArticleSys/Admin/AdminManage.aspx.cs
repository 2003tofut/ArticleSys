using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.Services;
using System.IO;
using ArticleSys.Model;

namespace ArticleSys.Admin
{
    public partial class AdminManage : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // 禁止页面缓存
            Response.Cache.SetCacheability(System.Web.HttpCacheability.NoCache);
            Response.Cache.SetNoStore();
            Response.Cache.SetExpires(DateTime.UtcNow.AddHours(-1));

            // 确保是管理员
            if (Session["IsAdmin"] == null || !(bool)Session["IsAdmin"])
            {
                Response.Redirect("../Login.aspx");
            }
        }

        //======================
        //     通用分页类
        //======================
        public class PagedResult<T>
        {
            public List<T> Data { get; set; }
            public int CurrentPage { get; set; }
            public int TotalPages { get; set; }
        }

        //======================
        //   文章 + 评论数（用于评论管理分页）
        //======================
        public class ArticleWithCommentCount
        {
            public int Id { get; set; }
            public string Title { get; set; }
            public string AuthorName { get; set; }
            public int CommentCount { get; set; }
        }

        //======================
        //   评论视图模型
        //======================
        public class CommentViewModel
        {
            public int Id { get; set; }
            public string Content { get; set; }
            public DateTime? CommentDate { get; set; }
            public string CommentUserName { get; set; }
        }

        //======================
        //   判断是否管理员
        //======================
        private static bool CheckAdmin()
        {
            return HttpContext.Current.Session["IsAdmin"] != null
                   && (bool)HttpContext.Current.Session["IsAdmin"];
        }

        //======================
        //   退出管理员登录
        //======================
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

        //======================
        //   文章管理分页
        //======================
        [WebMethod(EnableSession = true)]
        public static PagedResult<Articles> GetArticlesPaged(int pageIndex)
        {
            if (!CheckAdmin()) return null;

            int pageSize = 10; // 每页显示 10 条
            using (var db = new ArticleDBEntities())
            {
                db.Configuration.ProxyCreationEnabled = false;

                int totalCount = db.Articles.Count();
                int totalPages = (int)Math.Ceiling(totalCount / (double)pageSize);
                if (totalPages == 0) totalPages = 1; // 防止除 0

                // 纠正 pageIndex 越界
                if (pageIndex < 1) pageIndex = 1;
                if (pageIndex > totalPages) pageIndex = totalPages;

                var data = db.Articles
                             .OrderByDescending(a => a.PublishDate)
                             .Skip((pageIndex - 1) * pageSize)
                             .Take(pageSize)
                             .ToList();

                return new PagedResult<Articles>
                {
                    Data = data,
                    CurrentPage = pageIndex,
                    TotalPages = totalPages
                };
            }
        }

        //======================
        //   获取单篇文章（用于编辑）
        //======================
        [WebMethod(EnableSession = true)]
        public static Articles GetArticleById(int id)
        {
            if (!CheckAdmin()) return null;

            using (var db = new ArticleDBEntities())
            {
                db.Configuration.ProxyCreationEnabled = false;
                return db.Articles.FirstOrDefault(a => a.Id == id);
            }
        }

        //======================
        //   更新文章（修改标题、内容、封面图片）
        //======================
        [WebMethod(EnableSession = true)]
        public static bool UpdateArticle(int id, string title, string content, string coverImage)
        {
            if (!CheckAdmin()) return false;

            using (var db = new ArticleDBEntities())
            {
                var article = db.Articles.Find(id);
                if (article == null) return false;
                article.Title = title;
                article.Content = content;
                article.CoverImage = coverImage; // 更新封面图片字段
                db.SaveChanges();
                return true;
            }
        }

        //======================
        //   删除文章
        //======================
        [WebMethod(EnableSession = true)]
        public static bool DeleteArticle(int id)
        {
            if (!CheckAdmin()) return false;

            using (var db = new ArticleDBEntities())
            {
                // 手动开启事务
                using (var transaction = db.Database.BeginTransaction())
                {
                    try
                    {
                        // 获取文章及所有关联数据
                        var article = db.Articles
                            .Include("Comments")         // 字符串形式
                            .Include("UserFavorites")    // 字符串形式
                            .FirstOrDefault(a => a.Id == id);

                        if (article == null) return false;

                        // 1. 删除收藏记录
                        db.UserFavorites.RemoveRange(article.UserFavorites);

                        // 2. 删除评论
                        db.Comments.RemoveRange(article.Comments);

                        // 3. 删除文件（添加异常处理）
                        try
                        {
                            DeleteFileIfExists(article.AttachmentPath);
                            DeleteFileIfExists(article.CoverImage);
                        }
                        catch (Exception fileEx)
                        {
                            throw new Exception("文件删除失败：" + fileEx.Message);
                        }

                        // 4. 删除文章主体
                        db.Articles.Remove(article);

                        // 提交所有更改
                        db.SaveChanges();
                        transaction.Commit();

                        return true;
                    }
                    catch (Exception ex)
                    {
                        transaction.Rollback();
                        System.Diagnostics.Debug.WriteLine($"删除失败：{ex.ToString()}");
                        throw new Exception("删除操作失败：" + ex.Message);
                    }
                }
            }
        }

        private static void DeleteFileIfExists(string virtualPath)
        {
            if (string.IsNullOrEmpty(virtualPath)) return;

            try
            {
                string physicalPath = HttpContext.Current.Server.MapPath(virtualPath);
                if (File.Exists(physicalPath))
                {
                    // 重试机制（3次）
                    for (int i = 0; i < 3; i++)
                    {
                        try
                        {
                            File.Delete(physicalPath);
                            System.Diagnostics.Debug.WriteLine($"文件删除成功：{physicalPath}");
                            return;
                        }
                        catch (IOException) when (i < 2)
                        {
                            System.Threading.Thread.Sleep(1000); // 等待1秒后重试
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"文件删除异常：{ex.Message}");
                throw;
            }
        }

        //======================
        //   评论管理 -> 分页获取文章 + 评论数
        //======================
        [WebMethod(EnableSession = true)]
        public static PagedResult<ArticleWithCommentCount> GetArticlesWithCommentCountPaged(int pageIndex)
        {
            if (!CheckAdmin()) return null;

            int pageSize = 10; // 每页显示 10 条
            using (var db = new ArticleDBEntities())
            {
                db.Configuration.ProxyCreationEnabled = false;

                int totalCount = db.Articles.Count();
                int totalPages = (int)Math.Ceiling(totalCount / (double)pageSize);
                if (totalPages == 0) totalPages = 1;

                // 纠正 pageIndex 越界
                if (pageIndex < 1) pageIndex = 1;
                if (pageIndex > totalPages) pageIndex = totalPages;

                // 选出文章 + 评论数 + 作者用户名
                var data = db.Articles
                             .Select(a => new ArticleWithCommentCount
                             {
                                 Id = a.Id,
                                 Title = a.Title,
                                 AuthorName = a.Users.Username, // 文章作者
                                 CommentCount = a.Comments.Count()
                             })
                             .OrderByDescending(a => a.Id)
                             .Skip((pageIndex - 1) * pageSize)
                             .Take(pageSize)
                             .ToList();

                return new PagedResult<ArticleWithCommentCount>
                {
                    Data = data,
                    CurrentPage = pageIndex,
                    TotalPages = totalPages
                };
            }
        }

        //======================
        //   分页获取某篇文章的评论
        //======================
        [WebMethod(EnableSession = true)]
        public static PagedResult<CommentViewModel> GetCommentsByArticleIdPaged(int articleId, int pageIndex)
        {
            if (!CheckAdmin()) return null;

            int pageSize = 10; // 每页显示 10 条评论
            using (var db = new ArticleDBEntities())
            {
                db.Configuration.ProxyCreationEnabled = false;

                int totalCount = db.Comments.Count(c => c.ArticleId == articleId);
                int totalPages = (int)Math.Ceiling(totalCount / (double)pageSize);
                if (totalPages == 0) totalPages = 1;

                // 纠正 pageIndex 越界
                if (pageIndex < 1) pageIndex = 1;
                if (pageIndex > totalPages) pageIndex = totalPages;

                var data = db.Comments
                             .Where(c => c.ArticleId == articleId)
                             .OrderByDescending(c => c.CommentDate)
                             .Skip((pageIndex - 1) * pageSize)
                             .Take(pageSize)
                             .Select(c => new CommentViewModel
                             {
                                 Id = c.Id,
                                 Content = c.Content,
                                 CommentDate = c.CommentDate,
                                 CommentUserName = c.Users.Username
                             })
                             .ToList();

                return new PagedResult<CommentViewModel>
                {
                    Data = data,
                    CurrentPage = pageIndex,
                    TotalPages = totalPages
                };
            }
        }

        //======================
        //   用户管理分页
        //======================
        [WebMethod(EnableSession = true)]
        public static PagedResult<Users> GetUsersPaged(int pageIndex)
        {
            if (!CheckAdmin()) return null;

            int pageSize = 10;
            using (var db = new ArticleDBEntities())
            {
                db.Configuration.ProxyCreationEnabled = false;

                int totalCount = db.Users.Count();
                int totalPages = (int)Math.Ceiling(totalCount / (double)pageSize);
                if (totalPages == 0) totalPages = 1;

                if (pageIndex < 1) pageIndex = 1;
                if (pageIndex > totalPages) pageIndex = totalPages;

                var data = db.Users
                             .OrderBy(u => u.Id)
                             .Skip((pageIndex - 1) * pageSize)
                             .Take(pageSize)
                             .ToList();

                return new PagedResult<Users>
                {
                    Data = data,
                    CurrentPage = pageIndex,
                    TotalPages = totalPages
                };
            }
        }

        //======================
        //   删除评论
        //======================
        [WebMethod(EnableSession = true)]
        public static bool DeleteComment(int id)
        {
            if (!CheckAdmin()) return false;

            using (var db = new ArticleDBEntities())
            {
                var comment = db.Comments.Find(id);
                if (comment == null) return false;
                db.Comments.Remove(comment);
                db.SaveChanges();
                return true;
            }
        }

        //======================
        //   删除用户
        //======================
        [WebMethod(EnableSession = true)]
        public static bool DeleteUser(int id)
        {
            if (!CheckAdmin()) return false;

            using (var db = new ArticleDBEntities())
            {
                var user = db.Users.Find(id);
                // 不允许删除 admin 自己
                if (user == null || user.Username.ToLower() == "admin")
                    return false;

                db.Users.Remove(user);
                db.SaveChanges();
                return true;
            }
        }

        [WebMethod(EnableSession = true)]
        public static Users GetUserById(int id)
        {
            if (!CheckAdmin()) return null;

            using (var db = new ArticleDBEntities())
            {
                db.Configuration.ProxyCreationEnabled = false;
                return db.Users.FirstOrDefault(u => u.Id == id);
            }
        }

        [WebMethod(EnableSession = true)]
        public static bool UpdateUser(int id, string email, string phoneNumber)
        {
            if (!CheckAdmin()) return false;

            using (var db = new ArticleDBEntities())
            {
                var user = db.Users.FirstOrDefault(u => u.Id == id);
                if (user == null) return false;

                user.Email = email;
                user.PhoneNumber = phoneNumber;
                db.SaveChanges();

                return true;
            }
        }
    }
}
