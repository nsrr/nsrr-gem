# frozen_string_literal: true

require "test_helper"
require "test_helpers/capture"
require "artifice"
require "tmpdir"

require "nsrr/models/file"

module ModelsTests
  # Test to assure that file properties are assigned correctly.
  class FileTest < Minitest::Test
    include TestHelpers::Capture

    def test_new_file
      f = Nsrr::Models::File.new(file_params)
      assert_equal "wecare",          f.dataset_slug
      assert_equal "folder/test.txt", f.full_path
      assert_equal "folder/",         f.folder
      assert_equal "test.txt",        f.file_name
      assert_equal true,              f.is_file
      assert_equal 9,                 f.file_size
      assert_equal "abc",             f.file_checksum_md5
      assert_equal false,             f.archived
    end

    def test_download_escapes_brackets_in_folders_and_file_names
      assert_download_path("folder [2]/file [1].txt", "folder%20%5B2%5D/file%20%5B1%5D.txt")
    end

    def test_download_encodes_special_characters_as_path_data
      assert_download_path("forms/résumé+100%#.txt", "forms/r%C3%A9sum%C3%A9%2B100%25%23.txt")
    end

    def assert_download_path(path, encoded_path)
      name = ::File.basename(path)
      file = Nsrr::Models::File.new(file_params.merge("full_path" => path, "file_name" => name))
      requests = []
      app = proc do |env|
        requests << env["PATH_INFO"]
        [200, { "Content-Type" => "text/plain" }, ["test data"]]
      end

      Dir.mktmpdir do |dir|
        Dir.chdir(dir) do
          Artifice.activate_with(app) { util_capture { file.download("fast", "", "") } }
          version = Nsrr::VERSION::STRING.tr(".", "-")
          assert_equal ["/datasets/wecare/files/m/nsrr-gem-v#{version}/#{encoded_path}"], requests
          assert_equal "test data", ::File.read(name)
        end
      end
    end

    def file_params
      {
        "dataset" => "wecare",
        "full_path" => "folder/test.txt",
        "folder" => "folder/",
        "file_name" => "test.txt",
        "is_file" => true,
        "file_size" => 9,
        "file_checksum_md5" => "abc",
        "archived" => false
      }
    end
  end
end
