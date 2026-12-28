require "test_helper"

class BlogTest < ActionDispatch::IntegrationTest
  include PublicFolderHelper

  test "index lists published posts with their associations and hides drafts" do
    news = Railspress::Category.create!(name: "News")
    ruby = Railspress::Tag.create!(name: "ruby")
    Railspress::Post.create!(title: "First Post", status: :published, published_at: 2.days.ago, category: news, tags: [ ruby ])
    Railspress::Post.create!(title: "Second Post", status: :published, published_at: 1.day.ago, category: news, tags: [ ruby ])
    Railspress::Post.create!(title: "Secret Draft", status: :draft)

    get blog_url

    assert_response :success
    assert_select "h2", text: /First Post/
    assert_select "h2", text: /Second Post/
    assert_no_match(/Secret Draft/, response.body)
  end

  test "index shows an empty state when there are no posts" do
    get blog_url

    assert_response :success
    assert_select "p", text: I18n.t("blog.index.empty")
  end

  test "index renders one page of posts and links to the next" do
    (BlogController::PER_PAGE + 1).times do |index|
      Railspress::Post.create!(title: "Post #{index}", status: :published, published_at: index.hours.ago)
    end

    get blog_url

    assert_select "article", count: BlogController::PER_PAGE
    assert_select "h2", text: "Post 0"
    assert_select "nav.pagy a[rel=next][href=?]", blog_path(page: 2)
  end

  test "index renders the remaining posts on the second page" do
    (BlogController::PER_PAGE + 1).times do |index|
      Railspress::Post.create!(title: "Post #{index}", status: :published, published_at: index.hours.ago)
    end

    get blog_url(page: 2)

    assert_select "article", count: 1
    assert_select "h2", text: "Post #{BlogController::PER_PAGE}"
  end

  test "index sends a page past the last one to the last page, keeping the filter" do
    ruby = Railspress::Tag.create!(name: "ruby")
    (BlogController::PER_PAGE + 1).times do |index|
      Railspress::Post.create!(title: "Post #{index}", status: :published, published_at: index.hours.ago, tags: [ ruby ])
    end

    get blog_url(tag: ruby.slug, page: "9" * 19)

    assert_redirected_to blog_url(page: 2, tag: ruby.slug)
  end

  test "index keeps the tag filter in its page links" do
    ruby = Railspress::Tag.create!(name: "ruby")
    (BlogController::PER_PAGE + 1).times do |index|
      Railspress::Post.create!(title: "Post #{index}", status: :published, published_at: index.hours.ago, tags: [ ruby ])
    end

    get blog_url(tag: ruby.slug)

    assert_select "article", count: BlogController::PER_PAGE
    assert_select "nav.pagy a[rel=next][href=?]", "#{blog_path}?tag=#{ruby.slug}&page=2"
  end

  test "index filters by category" do
    news = Railspress::Category.create!(name: "News")
    Railspress::Post.create!(title: "In News", status: :published, published_at: 1.day.ago, category: news)
    Railspress::Post.create!(title: "Uncategorized", status: :published, published_at: 1.day.ago)

    get blog_url(category: news.slug)

    assert_response :success
    assert_select "h2", text: /In News/
    assert_no_match(/Uncategorized/, response.body)
  end

  test "index lists nothing for an unknown category" do
    Railspress::Post.create!(title: "Uncategorized", status: :published, published_at: 1.day.ago)

    get blog_url(category: "no-such-category")

    assert_response :success
    assert_select "p", text: I18n.t("blog.index.empty")
    assert_no_match(/Uncategorized/, response.body)
  end

  test "index ignores a filter that is not a slug" do
    Railspress::Post.create!(title: "First Post", status: :published, published_at: 1.day.ago)

    get blog_url, params: { category: { slug: "news" }, tag: { slug: "ruby" } }

    assert_response :success
    assert_select "h2", text: /First Post/
  end

  test "index sets its own page title" do
    get blog_url

    assert_select "title", "#{I18n.t('blog.index.meta_title')} | #{I18n.t('app_name')}"
  end

  test "index filters by tag" do
    ruby = Railspress::Tag.create!(name: "ruby")
    Railspress::Post.create!(title: "About Ruby", status: :published, published_at: 1.day.ago, tags: [ ruby ])
    Railspress::Post.create!(title: "About Go", status: :published, published_at: 1.day.ago)

    get blog_url(tag: ruby.slug)

    assert_response :success
    assert_select "h2", text: /About Ruby/
    assert_no_match(/About Go/, response.body)
  end

  test "index filtered by tag still shows every tag of each post" do
    ruby = Railspress::Tag.create!(name: "ruby")
    rails = Railspress::Tag.create!(name: "rails")
    Railspress::Post.create!(title: "Ruby on Rails", status: :published, published_at: 1.day.ago, tags: [ ruby, rails ])

    get blog_url(tag: ruby.slug)

    assert_select "a.badge[href=?]", blog_path(tag: ruby.slug)
    assert_select "a.badge[href=?]", blog_path(tag: rails.slug)
  end

  test "show renders a published post and uses its SEO fields" do
    post = Railspress::Post.create!(
      title: "My Post", status: :published, published_at: 1.day.ago,
      content: "Body content",
      meta_title: "Custom SEO title", meta_description: "Custom SEO description"
    )

    get blog_post_url(post.slug)

    assert_response :success
    assert_select "h1", text: /My Post/
    assert_includes response.body, "Body content"
    assert_select "title", text: /Custom SEO title/
  end

  test "show shares the post's header image, described by its title, on the large card, also in an app with no share image" do
    post = Railspress::Post.create!(title: "Photo Post", status: :published, published_at: 1.day.ago, content: "Some body")
    post.header_image.attach(io: File.open(Rails.root.join("test/fixtures/files/avatar.png")), filename: "header.png", content_type: "image/png")

    with_public_folder { get blog_post_url(post.slug) }

    assert_match %r{\Ahttp://www\.example\.com/rails/active_storage/.+/header\.png\z}, css_select("meta[property='og:image']").sole["content"]
    assert_select "meta[property='og:image:alt'][content='Photo Post']"
    assert_select "meta[name='twitter:card'][content='summary_large_image']"
    assert_select "link[rel='canonical'][href=?]", blog_post_url(post.slug)
  end

  test "show falls back to the title and excerpt for SEO when meta fields are blank" do
    post = Railspress::Post.create!(title: "Plain Post", status: :published, published_at: 1.day.ago, content: "Some body")

    get blog_post_url(post.slug)

    assert_response :success
    assert_select "title", text: /Plain Post/
  end

  test "show returns 404 for a draft" do
    draft = Railspress::Post.create!(title: "Draft Post", status: :draft)

    get blog_post_url(draft.slug)

    assert_response :not_found
  end

  test "show returns 404 for an unknown slug" do
    get blog_post_url("does-not-exist")

    assert_response :not_found
  end

  test "show serves a repeat visit without loading the rich text or its embeds" do
    post = published_post_with_embed("Cached body")
    get blog_post_url(post.slug)

    content_queries = []
    collect = ->(*, payload) { content_queries << payload[:sql] if payload[:sql].match?(/action_text_rich_texts|active_storage_blobs/) }
    ActiveSupport::Notifications.subscribed(collect, "sql.active_record") { get blog_post_url(post.slug) }

    assert_response :success
    assert_includes response.body, "Cached body"
    assert_select "figure.attachment img"
    assert_empty content_queries
  end

  test "show renders the new content after the post is edited" do
    post = published_post_with_embed("Old body")
    get blog_post_url(post.slug)

    post.update!(content: "New body")
    get blog_post_url(post.slug)

    assert_includes response.body, "New body"
    assert_no_match(/Old body/, response.body)
    assert_select "meta[name=description][content=?]", "New body"
  end

  private

  def published_post_with_embed(text)
    blob = ActiveStorage::Blob.create_and_upload!(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")
    content = "<p>#{text}</p>#{ActionText::Attachment.from_attachable(blob).to_html}"
    Railspress::Post.create!(title: "Embedded", status: :published, published_at: 1.day.ago, content: content)
  end

  test "the footer of the blog and of each post shows the loaded networks" do
    SocialLinks.create!(youtube: "@minegocio")
    post = Railspress::Post.create!(title: "First Post", status: :published, published_at: 1.day.ago)

    get blog_url
    assert_select "footer a[href='https://www.youtube.com/@minegocio']"

    get blog_post_url(post.slug)
    assert_select "footer a[href='https://www.youtube.com/@minegocio']"
  end
end
