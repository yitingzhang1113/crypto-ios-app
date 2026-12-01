platform :ios, '15.2'

target 'CryptoApp' do
  use_frameworks!

  pod 'RxSwift', '~> 6.10'   # 6.10.2: AtomicInt Sendable + Binder `let` warnings fixed; Xcode 26 / Swift 6.2 compatible
  pod 'RxCocoa', '~> 6.10'   # pulls RxRelay 6.10.x; resolves the RxCocoa delegate-proxy / deprecation warnings
  pod 'RxDataSources'        # resolves to 5.0.2 (latest); see note below on Differentiator warnings
  pod 'Kingfisher'
  pod 'Alamofire'
  pod 'lottie-ios'
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      current = config.build_settings['IPHONEOS_DEPLOYMENT_TARGET']

      if current.nil? || Gem::Version.new(current) < Gem::Version.new('15.2')
        config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.2'
      end
    end
  end
end