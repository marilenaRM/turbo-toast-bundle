<?php

declare(strict_types=1);

namespace MarilenaRM\TurboToastBundle\Tests\DependencyInjection;

use MarilenaRM\TurboToastBundle\MarilenaRMTurboToastBundle;
use PHPUnit\Framework\TestCase;
use Symfony\Component\DependencyInjection\ContainerBuilder;
use Symfony\Component\DependencyInjection\Extension\PrependExtensionInterface;

final class AssetMapperPathsTest extends TestCase
{
    public function testAssetsAreExposedUnderTheComposerPackageName(): void
    {
        $extension = (new MarilenaRMTurboToastBundle())->getContainerExtension();
        self::assertInstanceOf(PrependExtensionInterface::class, $extension);

        $container = new ContainerBuilder();
        $container->setParameter('kernel.environment', 'test');
        $container->setParameter('kernel.build_dir', sys_get_temp_dir());
        $extension->prepend($container);

        $root = \dirname(__DIR__, 2);
        self::assertSame([
            $root.'/assets/dist' => '@marilenarm/turbo-toast-bundle',
            $root.'/assets/styles' => '@marilenarm/turbo-toast-bundle/styles',
        ], $container->getExtensionConfig('framework')[0]['asset_mapper']['paths']);
    }
}
