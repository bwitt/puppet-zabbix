# frozen_string_literal: true

require 'spec_helper'
require 'fakefs/spec_helpers'

describe Puppet::Type.type(:zabbix_host).provider(:ruby) do
  let(:resource) do
    Puppet::Type.type(:zabbix_host).new(
      hostname: 'test1.example.com',
    )
  end
  let(:provider) { resource.provider }

  it 'be an instance of the correct provider' do
    expect(provider).to be_an_instance_of Puppet::Type::Zabbix_host::ProviderRuby
  end

  %i[instances prefetch].each do |method|
    it "responds to the class method #{method}" do
      expect(described_class).to respond_to(method)
    end
  end

  %i[create exists? destroy get_groupids get_templateids ipaddress use_ip port groups templates macros tags proxy].each do |method|
    it "responds to the instance method #{method}" do
      expect(described_class.new).to respond_to(method)
    end
  end

  describe '.instances' do
    let(:api_host) do
      {
        'hostid' => '10084',
        'host' => 'test1.example.com',
        'proxy_hostid' => '0',
        'tls_accept' => '1',
        'tls_connect' => '1',
        'tls_issuer' => '',
        'tls_subject' => '',
        'interfaces' => [{ 'interfaceid' => '1', 'type' => '1', 'main' => '1', 'ip' => '192.0.2.1', 'port' => '10050', 'useip' => '1', 'details' => [] }],
        'groups' => [{ 'name' => 'Linux servers' }],
        'parentTemplates' => [],
        'macros' => [],
        'tags' => [{ 'tag' => 'env', 'value' => 'prod' }],
      }
    end
    let(:zbx) { instance_double(ZabbixApi, proxies: instance_double(ZabbixApi::Proxies, all: {})) }

    before do
      allow(zbx).to receive(:query).with(hash_including(params: hash_including(selectTags: %w[tag value]))).and_return([api_host])
      allow(described_class).to receive(:zbx).and_return(zbx)
    end

    it 'returns the host tags' do
      expect(described_class.instances.first.tags).to eq([{ 'tag' => 'env', 'value' => 'prod' }])
    end
  end

  describe '#tags=' do
    let(:zbx) { instance_double(ZabbixApi, query: true) }

    before do
      allow(provider).to receive(:zbx).and_return(zbx)
      provider.instance_variable_set(:@property_hash, id: 10_084)
    end

    it 'replaces the host tags' do
      expect(zbx).to receive(:query).with(method: 'host.update', params: { hostid: 10_084, tags: [{ 'tag' => 'env', 'value' => 'prod' }] })
      provider.tags = [{ 'tag' => 'env', 'value' => 'prod' }]
    end
  end
end
