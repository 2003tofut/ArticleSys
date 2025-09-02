// 完整代码：ChatHandler.ashx.cs (无省略)

using System;
using System.Collections.Generic;
using System.Configuration;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Threading.Tasks;
using System.Web;
using System.Web.SessionState;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System.Runtime.Caching;
using System.Text;
using System.Data.SqlClient;
using System.Data;

namespace ArticleSys
{
    public class ChatHandler : IHttpHandler, IRequiresSessionState
    {
        private static readonly HttpClient _http = new HttpClient();
        private static readonly MemoryCache _cache = MemoryCache.Default;
        private const double CacheTtlSeconds = 300; // 缓存 5 分钟

        // 从 Web.config 获取数据库连接字符串
        private static readonly string _connStr = ConfigurationManager.ConnectionStrings["ArticleDB"]?.ConnectionString;

        public bool IsReusable => false;

        public void ProcessRequest(HttpContext context)
        {
            context.Response.ContentType = "application/json; charset=utf-8";

            if (!string.Equals(context.Request.HttpMethod, "POST", StringComparison.OrdinalIgnoreCase))
            {
                context.Response.StatusCode = (int)HttpStatusCode.MethodNotAllowed;
                context.Response.Write(JsonConvert.SerializeObject(new { error = "只接受 POST 请求" }));
                return;
            }

            try
            {
                string body;
                using (var reader = new StreamReader(context.Request.InputStream, Encoding.UTF8))
                {
                    body = reader.ReadToEnd();
                }

                if (string.IsNullOrWhiteSpace(body))
                {
                    context.Response.StatusCode = (int)HttpStatusCode.BadRequest;
                    context.Response.Write(JsonConvert.SerializeObject(new { error = "请求体不能为空" }));
                    return;
                }

                var jobject = JObject.Parse(body);
                string action = jobject["action"]?.ToString();

                // 根据 action 处理不同请求
                if (action == "getHistory")
                {
                    LoadHistory(context);
                    return;
                }

                // 处理聊天和图片生成
                string prompt = jobject["prompt"]?.ToString()?.Trim();
                bool isImage = jobject["isImage"]?.ToObject<bool>() == true;

                if (string.IsNullOrEmpty(prompt))
                {
                    context.Response.StatusCode = (int)HttpStatusCode.BadRequest;
                    context.Response.Write(JsonConvert.SerializeObject(new { error = "缺少 prompt 参数" }));
                    return;
                }

                // 获取当前用户ID，如果未登录则为 null
                int? userId = GetUserId(context);

                // 保存用户消息到数据库 (如果已登录)
                if (userId.HasValue)
                {
                    SaveToHistory(userId.Value, "User", prompt, isImage, null);
                }

                string apiKey = ConfigurationManager.AppSettings["THUDM_ApiKey"];
                if (string.IsNullOrEmpty(apiKey))
                {
                    throw new Exception("未在 Web.config 中配置 THUDM_ApiKey");
                }

                if (isImage)
                {
                    HandleImageRequest(context, prompt, apiKey, userId);
                }
                else
                {
                    HandleTextRequest(context, prompt, apiKey, userId);
                }
            }
            catch (Exception ex)
            {
                context.Response.StatusCode = 500;
                context.Response.Write(JsonConvert.SerializeObject(new { error = ex.Message }));
            }
        }

        private int? GetUserId(HttpContext context)
        {
            // !!! 重要: 请根据你的项目实际情况修改此处的 Session Key !!!
            if (context.Session["UserId"] != null && int.TryParse(context.Session["UserId"].ToString(), out int userId))
            {
                return userId;
            }
            return null; // 未登录用户返回 null
        }

        private void HandleTextRequest(HttpContext context, string prompt, string apiKey, int? userId)
        {
            string cacheKeyText = "chat_" + prompt.GetHashCode();
            string aiReply;

            if (_cache.Contains(cacheKeyText))
            {
                aiReply = (string)_cache.Get(cacheKeyText);
            }
            else
            {
                aiReply = ChatWithAIAsync(prompt, apiKey).GetAwaiter().GetResult();
                _cache.Set(cacheKeyText, aiReply, new CacheItemPolicy { AbsoluteExpiration = DateTimeOffset.Now.AddSeconds(CacheTtlSeconds) });
            }

            if (userId.HasValue)
            {
                SaveToHistory(userId.Value, "AI", aiReply, false, null);
            }

            context.Response.StatusCode = 200;
            context.Response.Write(JsonConvert.SerializeObject(new { d = aiReply }));
        }

        private void HandleImageRequest(HttpContext context, string prompt, string apiKey, int? userId)
        {
            bool isRegenRequest = new[] { "重新生成", "再来一张", "换一张", "重来", "重置", "再给一张" }.Any(k => prompt.IndexOf(k, StringComparison.OrdinalIgnoreCase) >= 0);
            string lastImagePrompt = context.Session["LastImagePrompt"] as string;

            string actualPrompt = prompt;
            if (isRegenRequest)
            {
                if (string.IsNullOrEmpty(lastImagePrompt))
                {
                    context.Response.StatusCode = 400;
                    context.Response.Write(JsonConvert.SerializeObject(new { error = "没有可供重新生成的先前提示。" }));
                    return;
                }
                actualPrompt = lastImagePrompt;
            }
            else
            {
                if (prompt.StartsWith("画:")) actualPrompt = prompt.Substring(2).Trim();
                else if (prompt.StartsWith("画图:")) actualPrompt = prompt.Substring(3).Trim();
                context.Session["LastImagePrompt"] = actualPrompt;
            }

            string cacheKeyImage = "image_" + actualPrompt.GetHashCode();
            string imageUrl;

            if (!isRegenRequest && _cache.Contains(cacheKeyImage))
            {
                imageUrl = (string)_cache.Get(cacheKeyImage);
            }
            else
            {
                imageUrl = GenerateImageAsync(actualPrompt, apiKey).GetAwaiter().GetResult();
                _cache.Set(cacheKeyImage, imageUrl, new CacheItemPolicy { AbsoluteExpiration = DateTimeOffset.Now.AddSeconds(CacheTtlSeconds) });
            }

            if (userId.HasValue)
            {
                SaveToHistory(userId.Value, "AI", $"图片生成指令: {actualPrompt}", true, imageUrl);
            }

            context.Response.StatusCode = 200;
            context.Response.Write(JsonConvert.SerializeObject(new { imageUrl }));
        }

        private void LoadHistory(HttpContext context)
        {
            int? userId = GetUserId(context);
            if (!userId.HasValue)
            {
                context.Response.Write("[]");
                return;
            }

            if (string.IsNullOrEmpty(_connStr))
            {
                throw new Exception("数据库连接字符串 'ArticleDB' 未在 Web.config 中配置。");
            }

            var history = new List<object>();
            using (var conn = new SqlConnection(_connStr))
            {
                string sql = "SELECT Sender, Message, IsImage, ImageUrl FROM ChatHistory WHERE UserId = @UserId AND CreatedAt >= DATEADD(day, -7, GETDATE()) ORDER BY CreatedAt ASC";
                using (var cmd = new SqlCommand(sql, conn))
                {
                    cmd.Parameters.AddWithValue("@UserId", userId.Value);
                    conn.Open();
                    using (var reader = cmd.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            history.Add(new
                            {
                                sender = reader["Sender"].ToString(),
                                message = reader["Message"].ToString(),
                                isImage = Convert.ToBoolean(reader["IsImage"]),
                                imageUrl = reader["ImageUrl"] == DBNull.Value ? null : reader["ImageUrl"].ToString()
                            });
                        }
                    }
                }
            }
            context.Response.Write(JsonConvert.SerializeObject(history));
        }

        private void SaveToHistory(int userId, string sender, string message, bool isImage, string imageUrl)
        {
            if (string.IsNullOrEmpty(_connStr)) return;

            try
            {
                using (var conn = new SqlConnection(_connStr))
                {
                    string sql = "INSERT INTO ChatHistory (UserId, Sender, Message, IsImage, ImageUrl, CreatedAt) VALUES (@UserId, @Sender, @Message, @IsImage, @ImageUrl, GETDATE())";
                    using (var cmd = new SqlCommand(sql, conn))
                    {
                        cmd.Parameters.AddWithValue("@UserId", userId);
                        cmd.Parameters.AddWithValue("@Sender", sender);
                        cmd.Parameters.AddWithValue("@Message", message);
                        cmd.Parameters.AddWithValue("@IsImage", isImage);
                        cmd.Parameters.AddWithValue("@ImageUrl", (object)imageUrl ?? DBNull.Value);
                        conn.Open();
                        cmd.ExecuteNonQuery();
                    }
                }
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine("保存聊天记录失败: " + ex.Message);
            }
        }

        private static async Task<string> ChatWithAIAsync(string prompt, string apiKey)
        {
            var payload = new
            {
                model = "Qwen/Qwen3-8B",
                messages = new[]
                {
                    new { role = "system", content = "You are a helpful assistant." },
                    new { role = "user",   content = prompt }
                },
                stream = false,
                max_tokens = 512,
                min_p = 0.05,
                top_p = 0.7,
                top_k = 50,
                frequency_penalty = 0.5,
                n = 1,
                response_format = new { type = "text" },
                tools = Array.Empty<object>()
            };

            string jsonBody = JsonConvert.SerializeObject(payload);
            using (var content = new StringContent(jsonBody, Encoding.UTF8, "application/json"))
            {
                _http.DefaultRequestHeaders.Clear();
                _http.DefaultRequestHeaders.Add("Authorization", $"Bearer {apiKey}");

                var resp = await _http.PostAsync("https://api.siliconflow.cn/v1/chat/completions", content)
                                      .ConfigureAwait(false);
                string respText = await resp.Content.ReadAsStringAsync().ConfigureAwait(false);

                if (!resp.IsSuccessStatusCode)
                    throw new Exception($"第三方 Chat 接口返回 {(int)resp.StatusCode}：{respText}");

                dynamic result = JsonConvert.DeserializeObject(respText);
                return (string)result.choices[0].message.content;
            }
        }

        private static async Task<string> GenerateImageAsync(string prompt, string apiKey)
        {
            var payload = new
            {
                model = "Kwai-Kolors/Kolors",
                prompt = prompt,
                negative_prompt = "",
                image_size = "1024x1024",
                batch_size = 1,
                seed = 4999999999,
                num_inference_steps = 20,
                guidance_scale = 7.5
            };

            string jsonBody = JsonConvert.SerializeObject(payload);
            using (var content = new StringContent(jsonBody, Encoding.UTF8, "application/json"))
            {
                _http.DefaultRequestHeaders.Clear();
                _http.DefaultRequestHeaders.Add("Authorization", $"Bearer {apiKey}");

                var resp = await _http.PostAsync("https://api.siliconflow.cn/v1/images/generations", content)
                                      .ConfigureAwait(false);
                string respText = await resp.Content.ReadAsStringAsync().ConfigureAwait(false);

                if (!resp.IsSuccessStatusCode)
                    throw new Exception($"图片生成接口返回 {(int)resp.StatusCode}：{respText}");

                dynamic result = JsonConvert.DeserializeObject(respText);
                return (string)result.images[0].url;
            }
        }
    }
}