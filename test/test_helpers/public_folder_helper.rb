module PublicFolderHelper
  def with_public_folder(*files)
    public_folder = Rails.application.paths["public"].to_a
    Dir.mktmpdir do |dir|
      files.each { |file| FileUtils.touch(File.join(dir, file)) }
      Rails.application.paths["public"] = dir
      yield
    end
  ensure
    Rails.application.paths["public"] = public_folder
  end
end
