require "test_helper"

class SocialLinksTest < ActiveSupport::TestCase
  test "a username becomes the link of that network's profile" do
    links = SocialLinks.new(instagram: "@minegocio", tiktok: "minegocio", youtube: "@minegocio", x: "minegocio",
      facebook: "minegocio", pinterest: "minegocio", telegram: "@minegocio", threads: "@mi.negocio")

    assert_equal "https://www.instagram.com/minegocio", links.instagram
    assert_equal "https://www.tiktok.com/@minegocio", links.tiktok
    assert_equal "https://www.youtube.com/@minegocio", links.youtube
    assert_equal "https://x.com/minegocio", links.x
    assert_equal "https://www.facebook.com/minegocio", links.facebook
    assert_equal "https://www.pinterest.com/minegocio", links.pinterest
    assert_equal "https://t.me/minegocio", links.telegram
    assert_equal "https://www.threads.com/@mi.negocio", links.threads
    assert links.valid?
  end

  test "a name alone in LinkedIn becomes the link of a company page" do
    assert_equal "https://www.linkedin.com/company/mi-negocio", SocialLinks.new(linkedin: "mi-negocio").linkedin
  end

  test "a pasted link is kept, with https and without what follows the question mark" do
    links = SocialLinks.new(instagram: " http://instagram.com/minegocio?igsh=abc123 ", facebook: "www.facebook.com/minegocio")

    assert_equal "https://instagram.com/minegocio", links.instagram
    assert_equal "https://www.facebook.com/minegocio", links.facebook
    assert links.valid?
  end

  test "a Google Maps link keeps what follows the question mark" do
    links = SocialLinks.new(google_maps: "https://www.google.com/maps/place/Mi+Negocio?entry=ttu")

    assert_equal "https://www.google.com/maps/place/Mi+Negocio?entry=ttu", links.google_maps
    assert links.valid?
    assert SocialLinks.new(google_maps: "https://maps.app.goo.gl/AbC123").valid?
  end

  test "a Facebook page with no username keeps its id" do
    links = SocialLinks.new(facebook: "https://www.facebook.com/profile.php?id=100012345&mibextid=abc123")

    assert_equal "https://www.facebook.com/profile.php?id=100012345", links.facebook
    assert links.valid?
  end

  test "Pinterest and Google Maps take the links of their country sites" do
    [ "https://www.pinterest.co.uk/minegocio", "https://www.pinterest.fr/minegocio", "https://ar.pinterest.com/minegocio",
      "https://www.pinterest.com.mx/minegocio" ].each do |url|
      assert SocialLinks.new(pinterest: url).valid?, url
    end

    [ "https://www.google.com.ar/maps/place/Mi+Negocio", "https://www.google.es/maps/place/Mi+Negocio",
      "https://www.google.co.uk/maps?cid=123", "https://maps.google.com.ar/?cid=123" ].each do |url|
      links = SocialLinks.new(google_maps: url)

      assert_equal url, links.google_maps
      assert links.valid?, url
    end
  end

  test "a country site of another company is not taken for the network" do
    [ "https://www.pinterest.co.uk.otrositio.example/minegocio", "https://pinterest.otrositio.example/minegocio",
      "https://www.pinterestt.fr/minegocio" ].each do |url|
      assert_not SocialLinks.new(pinterest: url).valid?, url
    end
    assert_not SocialLinks.new(google_maps: "https://www.google.com.ar/search?q=minegocio").valid?
  end

  test "WhatsApp takes the number and builds its link" do
    assert_equal "https://wa.me/5491112345678", SocialLinks.new(whatsapp: "+54 9 11 1234-5678").whatsapp
    assert_equal "https://wa.me/5491112345678", SocialLinks.new(whatsapp: "https://api.whatsapp.com/send?phone=5491112345678&text=Hola").whatsapp
    assert_equal "https://wa.me/5491112345678", SocialLinks.new(whatsapp: "wa.me/5491112345678").whatsapp
  end

  test "X takes twitter.com links and Threads takes threads.net and threads.com" do
    assert SocialLinks.new(x: "https://twitter.com/minegocio", threads: "https://www.threads.net/@minegocio").valid?
    assert SocialLinks.new(threads: "https://www.threads.com/@minegocio").valid?
  end

  test "a link of another site is rejected and says which network the field is for" do
    [ "https://otrositio.example/minegocio", "https://instagram.com.otrositio.example/minegocio",
      "https://otrositio.example/instagram.com/minegocio", "https://instagram.com@otrositio.example/",
      "https://www.facebook.com/minegocio", "https://notinstagram.com/minegocio" ].each do |url|
      links = SocialLinks.new(instagram: url)

      assert_not links.valid?, url
      assert links.errors.of_kind?(:instagram, :invalid), url
    end
  end

  test "a link that is not https of that network is never saved" do
    [ "ftp://instagram.com/minegocio", "javascript:alert(1)", "javascript://instagram.com/%0aalert(1)",
      "mi negocio", "https://instagram.com/mi negocio", "https://instagram.com/\"><script>" ].each do |value|
      assert_not SocialLinks.new(instagram: value).valid?, value
    end
  end

  test "Google Maps takes only a link of Google Maps" do
    assert_not SocialLinks.new(google_maps: "@minegocio").valid?
    assert_not SocialLinks.new(google_maps: "https://www.google.com/search?q=minegocio").valid?
  end

  test "WhatsApp takes no username" do
    assert_not SocialLinks.new(whatsapp: "minegocio").valid?
  end

  test "an empty field removes that network" do
    links = SocialLinks.create!(instagram: "@minegocio", facebook: "minegocio")

    links.update!(instagram: "  ")

    assert_nil links.reload.instagram
    assert_equal({ facebook: "https://www.facebook.com/minegocio" }, links.links)
  end

  test "lists only the loaded networks, in the order of the form" do
    links = SocialLinks.new(google_maps: "https://maps.app.goo.gl/AbC123", instagram: "@minegocio", whatsapp: "5491112345678")

    assert_equal %i[instagram whatsapp google_maps], links.links.keys
  end

  test "the profiles for search engines leave WhatsApp out" do
    links = SocialLinks.new(instagram: "@minegocio", whatsapp: "5491112345678")

    assert_equal [ "https://www.instagram.com/minegocio" ], links.profile_urls
  end

  test "current is the saved record, or an empty one before the first save" do
    assert_empty SocialLinks.current.links
    assert SocialLinks.current.new_record?

    saved = SocialLinks.create!(instagram: "@minegocio")

    assert_equal saved, SocialLinks.current
  end
end
